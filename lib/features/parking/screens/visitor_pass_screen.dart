import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/app_colors.dart';

/// Resident-facing screen: collect visitor details, create a pass, and show
/// the QR. The selected parking bay (from the slot screen) is pre-assigned.
class VisitorPassScreen extends StatefulWidget {
  /// Optional slot id chosen from the parking screen.
  final String? selectedSlotId;

  const VisitorPassScreen({super.key, this.selectedSlotId});

  @override
  State<VisitorPassScreen> createState() => _VisitorPassScreenState();
}

class _VisitorPassScreenState extends State<VisitorPassScreen> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _vehicleController = TextEditingController();
  final _purposeController = TextEditingController();

  String? _generatedCode;
  String? _assignedSlot;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _vehicleController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  Future<void> _createPass() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final currentUser = _supabase.auth.currentUser;
      if (currentUser == null) throw Exception('No active session');

      final DateTime now = DateTime.now();
      final DateTime expiry = now.add(const Duration(hours: 24));
      final phone = _phoneController.text.trim();
      final vehicle = _vehicleController.text.trim();

      // Generate a cryptographically-secure, collision-checked 6-digit code.
      // Random.secure() is non-deterministic; the DB UNIQUE constraint is the
      // final safety net — on collision we retry up to 5 times.
      String passCode = '';
      for (int attempt = 0; attempt < 5; attempt++) {
        final candidate =
            (100000 + Random.secure().nextInt(900000)).toString();
        final exists = await _supabase
            .from('visitor_passes')
            .select('id')
            .eq('pass_code', candidate)
            .maybeSingle();
        if (exists == null) {
          passCode = candidate;
          break;
        }
      }
      if (passCode.isEmpty) {
        throw Exception('Could not allocate a unique pass code. Try again.');
      }

      // Insert the pass, linking the chosen slot at creation so the pass and
      // slot stay in sync (assigned_slot_id is TEXT, matching parking_slots.id).
      // NOTE: status must be lowercase to match the `pass_status` Postgres enum.
      // NOTE: RLS policy `passes_insert_resident` requires created_by + created_by_role.
      await _supabase.from('visitor_passes').insert({
        'visitor_name': _nameController.text.trim(),
        'visitor_phone': phone.isEmpty ? null : phone,
        'vehicle_number': vehicle.isEmpty ? null : vehicle,
        'purpose': _purposeController.text.trim().isEmpty
            ? 'Visiting'
            : _purposeController.text.trim(),
        'pass_code': passCode,
        'status': 'active', // lowercase enum value
        'user_id': currentUser.id,
        'created_by': currentUser.id, // required by RLS
        'created_by_role': 'resident', // required by RLS
        'host_resident_id': currentUser.id,
        if (widget.selectedSlotId != null)
          'assigned_slot_id': widget.selectedSlotId, // link slot to pass
        'valid_until': expiry.toUtc().toIso8601String(),
        'created_at': now.toUtc().toIso8601String(),
      });

      // If a slot was selected, reserve it for this visitor.
      if (widget.selectedSlotId != null) {
        await _supabase.from('parking_slots').update({
          'is_available': false,
          'user_id': currentUser.id,
        }).eq('id', widget.selectedSlotId!);
      }

      setState(() {
        _generatedCode = passCode;
        _assignedSlot = widget.selectedSlotId;
      });

      _showSnack('Pass created! Share the QR with your visitor.',
          color: AppColors.success);
    } on PostgrestException catch (e) {
      // Surface DB schema problems clearly so they can be fixed.
      if (e.message.contains('valid_until') || e.message.contains('column')) {
        _showSnack(
          'DB missing a column (${e.message}). Run the migration SQL.',
          color: AppColors.error,
        );
      } else {
        _showSnack('Error: ${e.message}', color: AppColors.error);
      }
    } catch (e) {
      _showSnack('Error generating pass: $e', color: AppColors.error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, {Color color = AppColors.primary}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _copyCode() {
    if (_generatedCode == null) return;
    Clipboard.setData(ClipboardData(text: _generatedCode!));
    _showSnack('Pass code copied', color: AppColors.success);
  }

  @override
  Widget build(BuildContext context) {
    final showQr = _generatedCode != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Create Visitor Pass'),
        backgroundColor: AppColors.background,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: showQr
            ? _buildQrView()
            : Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.selectedSlotId != null) ...[
                      _SlotChip(slotId: widget.selectedSlotId!),
                      const SizedBox(height: 16),
                    ],
                    _buildField(
                      controller: _nameController,
                      label: 'Visitor Name',
                      hint: 'e.g. Rahul Sharma',
                      icon: Icons.person_outline,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _phoneController,
                      label: 'Mobile Number',
                      hint: '98765 43210',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        if (v.trim().length != 10) return 'Enter 10 digits';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _vehicleController,
                      label: 'Vehicle Number (Optional)',
                      hint: 'MH-01-AB-1234',
                      icon: Icons.directions_car_outlined,
                      capitalization: TextCapitalization.characters,
                    ),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _purposeController,
                      label: 'Purpose of Visit (Optional)',
                      hint: 'Visiting / Delivery / Maintenance',
                      icon: Icons.info_outline,
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _createPass,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textOnPrimary,
                          disabledBackgroundColor: AppColors.border,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppColors.textOnPrimary,
                                ),
                              )
                            : const Text(
                                'Generate Pass & QR',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  // ── QR result view ──────────────────────────────────────────────────────────
  Widget _buildQrView() {
    return Column(
      children: [
        const SizedBox(height: 8),
        const Text(
          'Pass Created',
          style: TextStyle(
            color: AppColors.success,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: QrImageView(
                  data: _generatedCode!,
                  version: QrVersions.auto,
                  size: 200,
                  gapless: false,
                  foregroundColor: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Pass Code',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: _copyCode,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _generatedCode!,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 6,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.copy_rounded,
                        size: 18, color: AppColors.primary),
                  ],
                ),
              ),
              if (_assignedSlot != null) ...[
                const SizedBox(height: 16),
                _SlotChip(slotId: _assignedSlot!, compact: true),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'This QR is single-use per entry and expires in 24 hours.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Done'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.borderStrong),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _generatedCode = null;
                    _nameController.clear();
                    _phoneController.clear();
                    _vehicleController.clear();
                    _purposeController.clear();
                  });
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('New'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPrimary,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Reusable field ───────────────────────────────────────────────────────────
  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization capitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      textCapitalization: capitalization,
      validator: validator,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        labelText: label,
        hintText: hint,
        counterText: '',
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  final String slotId;
  final bool compact;

  const _SlotChip({required this.slotId, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? null : double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 14,
        vertical: compact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(compact ? 20 : 14),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: compact
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          Icon(Icons.local_parking_rounded,
              size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              compact ? 'Bay $slotId' : 'Parking reserved: Bay $slotId',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
