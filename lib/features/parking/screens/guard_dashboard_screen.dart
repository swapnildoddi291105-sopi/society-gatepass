import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/qr_scanner_overlay.dart';

class GuardDashboardScreen extends StatefulWidget {
  const GuardDashboardScreen({super.key});

  @override
  State<GuardDashboardScreen> createState() => _GuardDashboardScreenState();
}

class _GuardDashboardScreenState extends State<GuardDashboardScreen> {
  final _supabase = Supabase.instance.client;
  final _codeController = TextEditingController();

  Map<String, dynamic>? _foundPass;
  bool _isSearching = false;
  String? _selectedSlot;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _lookupPassCode() async {
    final searchVal = _codeController.text.trim();
    if (searchVal.isEmpty) return;

    setState(() {
      _isSearching = true;
      _foundPass = null;
      _selectedSlot = null;
    });

    try {
      final response = await _supabase
          .from('visitor_passes')
          .select()
          .eq('pass_code', searchVal)
          .maybeSingle();

      if (response == null) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pass code not valid or matching')),
          );
        return;
      }

      // Check Expiry
      if (response['valid_until'] != null) {
        final DateTime validUntil = DateTime.parse(response['valid_until']);
        if (validUntil.isBefore(DateTime.now()) &&
            response['status'] == 'active') {
          await _supabase
              .from('visitor_passes')
              .update({'status': 'expired'}) // lowercase enum
              .eq('id', response['id']);
          response['status'] = 'expired';
        }
      }

      setState(() => _foundPass = response);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lookup Error: $e')),
        );
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _approveEntryAndOccupySlot(dynamic passId, String slotName) async {
    try {
      final guardId = _supabase.auth.currentUser?.id;
      final now = DateTime.now().toUtc().toIso8601String();

      // 1. Mark pass used + assign slot (column is `assigned_slot_id`, TEXT).
      await _supabase
          .from('visitor_passes')
          .update({
            'status': 'used',
            'assigned_slot_id': slotName,
          })
          .eq('id', passId);

      // 2. Flip the slot to occupied.
      await _supabase
          .from('parking_slots')
          .update({'is_available': false, 'user_id': _foundPass?['user_id']})
          .eq('id', slotName);

      // 3. Insert a visit_log row — this is what fires the DB trigger
      //    `trg_assign_parking` (FCFS slot assignment / waitlist routing).
      //    Using entry_method 'manual_code' since the camera scanner is optional.
      await _supabase.from('visit_logs').insert({
        'pass_id': passId,
        'parking_slot_id': slotName,
        'gate_guard_id': guardId,
        'entry_time': now,
        'entry_method': 'manual_code',
      });

      // 4. Send a push notification to the resident host (best-effort).
      await _notifyHost(_foundPass?['user_id'], 'Visitor Arrived',
          'Your visitor has checked in at Bay $slotName.');

      setState(() {
        if (_foundPass != null) {
          _foundPass!['status'] = 'used';
          _foundPass!['assigned_slot_id'] = slotName;
        }
      });

      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Entry Checked In: Bay $slotName occupied.')),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Check-In failed: $e')),
        );
    }
  }

  Future<void> _processExitAndFreeSlot(dynamic passId, String? slotName) async {
    try {
      final guardId = _supabase.auth.currentUser?.id;
      final now = DateTime.now().toUtc().toIso8601String();

      // 1. Mark the pass as checked out.
      await _supabase
          .from('visitor_passes')
          .update({'status': 'checked_out'})
          .eq('id', passId);

      // 2. Free the physical slot.
      if (slotName != null) {
        await _supabase
            .from('parking_slots')
            .update({'is_available': true, 'user_id': null})
            .eq('id', slotName);
      }

      // 3. Close the open visit_log row (record exit time + guard).
      await _supabase
          .from('visit_logs')
          .update({
            'exit_time': now,
            'exit_guard_id': guardId,
            'exit_method': 'manual',
          })
          .eq('pass_id', passId)
          .isFilter('exit_time', null);

      // 4. Notify the resident host their visitor has left.
      await _notifyHost(_foundPass?['user_id'], 'Visitor Exited',
          'Your visitor has left the premises.');

      setState(() {
        if (_foundPass != null) _foundPass!['status'] = 'checked_out';
      });

      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checkout Complete: Slot Released.')),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Checkout failed: $e')),
        );
    }
  }

  /// Best-effort in-app notification row. FCM push is delivered separately by
  /// the DB webhook/edge function on the `notifications` insert.
  Future<void> _notifyHost(
      String? hostId, String title, String body) async {
    if (hostId == null) return;
    try {
      await _supabase.from('notifications').insert({
        'recipient_id': hostId,
        'role': 'resident',
        'type': 'visitor_entered',
        'title': title,
        'body': body,
        // notifications.pass_id is INT — pass the raw value, not a string.
        'pass_id': _foundPass?['id'],
      });
    } catch (_) {
      // Non-fatal: a missing RLS grant or column type mismatch shouldn't
      // break check-in. The visit_logs insert above is the source of truth.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Security Gate Terminal',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Verify visitor passes and manage parking',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Verify 6-Digit Pass Code',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filled(
                onPressed: _isSearching ? null : _lookupPassCode,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPrimary,
                ),
                icon: _isSearching
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textOnPrimary,
                        ),
                      )
                    : const Icon(Icons.search),
              ),
              const SizedBox(width: 8),
              // QR camera scanner button — opens full-screen scanner, fills
              // the code field on detection, then auto-triggers lookup.
              IconButton.filled(
                onPressed: _isSearching
                    ? null
                    : () async {
                        final code = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const QrScannerOverlay(),
                          ),
                        );
                        if (code != null && code is String && mounted) {
                          _codeController.text = code;
                          _lookupPassCode();
                        }
                      },
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPrimary,
                ),
                icon: const Icon(Icons.qr_code_scanner_rounded),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (_foundPass != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.person_outline,
                            color: AppColors.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _foundPass!['visitor_name'] ?? 'Unknown',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _foundPass!['status'] == 'active'
                              ? AppColors.successContainer
                              : AppColors.warningContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_foundPass!['status']}',
                          style: TextStyle(
                            color: _foundPass!['status'] == 'active'
                                ? AppColors.success
                                : AppColors.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.info_outline,
                          size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Text(
                        'Purpose: ${_foundPass!['purpose'] ?? 'N/A'}',
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (_foundPass!['status'] == 'active') ...[
                    FutureBuilder<List<Map<String, dynamic>>>(
                      future: _supabase
                          .from('parking_slots')
                          .select('id')
                          .eq('is_available', true)
                          .order('id'),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData)
                          return const LinearProgressIndicator(
                            color: AppColors.primary,
                          );
                        final availableSlots = snapshot.data!;

                        return DropdownButtonFormField<String>(
                          dropdownColor: AppColors.surface,
                          style: const TextStyle(
                              color: AppColors.textPrimary),
                          value: _selectedSlot,
                          hint: const Text('Select Available Parking Bay'),
                          items: availableSlots.map((s) {
                            return DropdownMenuItem(
                              value: s['id'].toString(),
                              child: Text('Bay ${s['id']}'),
                            );
                          }).toList(),
                          onChanged: (val) =>
                              setState(() => _selectedSlot = val),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: AppColors.textOnSuccess,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _selectedSlot == null
                            ? null
                            : () => _approveEntryAndOccupySlot(
                                _foundPass!['id'],
                                _selectedSlot!,
                              ),
                        child: const Text(
                          'Authorize Entry',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ] else if (_foundPass!['status'] == 'used') ...[
                    Row(
                      children: [
                        const Icon(Icons.local_parking,
                            color: AppColors.textMuted, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Assigned: Bay ${_foundPass!['assigned_slot_id'] ?? 'N/A'}',
                          style: const TextStyle(
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: AppColors.textOnPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _processExitAndFreeSlot(
                          _foundPass!['id'],
                          _foundPass!['assigned_slot_id'],
                        ),
                        child: const Text(
                          'Log Complete Exit',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
