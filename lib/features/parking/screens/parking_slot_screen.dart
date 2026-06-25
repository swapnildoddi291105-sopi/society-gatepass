import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import 'visitor_pass_screen.dart';
import 'visitor_history_screen.dart';

class ParkingSlotScreen extends StatefulWidget {
  const ParkingSlotScreen({super.key});

  @override
  State<ParkingSlotScreen> createState() => _ParkingSlotScreenState();
}

class _ParkingSlotScreenState extends State<ParkingSlotScreen> {
  final _supabase = Supabase.instance.client;
  late final Stream<List<Map<String, dynamic>>> _slotsStream;

  /// The slot the resident tapped to book. Only free slots are selectable.
  String? _selectedSlotId;

  @override
  void initState() {
    super.initState();
    _slotsStream = _supabase
        .from('parking_slots')
        .stream(primaryKey: ['id'])
        .order('id', ascending: true);
  }

  void _onContinueToPass(String slotId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VisitorPassScreen(selectedSlotId: slotId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _slotsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Error loading slots: ${snapshot.error}',
                style: const TextStyle(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final slots = snapshot.data!;
        final freeCount =
            slots.where((s) => (s['is_available'] ?? false) == true).length;
        final isFull = freeCount == 0;

        return Column(
          children: [
            // ── Header row: history + availability summary ──────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Visitor Bays',
                          style: Theme.of(context).textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isFull
                              ? 'All slots occupied — waitlist enabled'
                              : '$freeCount of ${slots.length} slots free',
                          style: TextStyle(
                            color: isFull ? AppColors.error : AppColors.success,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Visitor history',
                    icon: const Icon(Icons.history_rounded),
                    color: AppColors.primary,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const VisitorHistoryScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ── Instruction ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Tap a free bay to create a visitor pass & QR.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Slot list ────────────────────────────────────────────────────
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                itemCount: slots.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final slot = slots[index];
                  final String slotId = slot['id'].toString();
                  final bool isFree = (slot['is_available'] ?? false) == true;
                  final bool isSelected = _selectedSlotId == slotId;

                  return _SlotCard(
                    slotId: slotId,
                    isFree: isFree,
                    isSelected: isSelected,
                    onTap: () {
                      if (!isFree) return;
                      setState(() {
                        _selectedSlotId =
                            _selectedSlotId == slotId ? null : slotId;
                      });
                    },
                  );
                },
              ),
            ),

            // ── Continue button ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _selectedSlotId == null
                      ? null
                      : () => _onContinueToPass(_selectedSlotId!),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textOnPrimary,
                    disabledBackgroundColor: AppColors.border,
                    disabledForegroundColor: AppColors.textMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.qr_code_rounded),
                  label: Text(
                    _selectedSlotId == null
                        ? 'Select a free bay'
                        : 'Create Pass for Bay $_selectedSlotId',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SlotCard extends StatelessWidget {
  final String slotId;
  final bool isFree;
  final bool isSelected;
  final VoidCallback onTap;

  const _SlotCard({
    required this.slotId,
    required this.isFree,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isFree ? AppColors.success : AppColors.error;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : color.withValues(alpha: 0.35),
            width: isSelected ? 2 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isSelected ? AppColors.primary : color)
                    .withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSelected
                    ? Icons.qr_code_rounded
                    : Icons.directions_car_filled_rounded,
                color: isSelected ? AppColors.primary : color,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Visitor Bay $slotId',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isSelected
                        ? 'Selected — tap again to deselect'
                        : (isFree ? 'Vacant & available' : 'Occupied'),
                    style: TextStyle(
                      color: isSelected
                          ? AppColors.primary
                          : (isFree
                              ? AppColors.success
                              : AppColors.textSecondary),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isFree
                    ? AppColors.successContainer
                    : AppColors.errorContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isFree ? 'FREE' : 'BUSY',
                style: TextStyle(
                  color: isFree ? AppColors.success : AppColors.error,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
