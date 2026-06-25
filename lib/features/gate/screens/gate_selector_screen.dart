import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/gradient_button.dart';

enum LaneStatus { open, waiting, blocked }

class GateLane {
  final String id;
  final String label;
  final LaneStatus status;

  const GateLane({
    required this.id,
    required this.label,
    required this.status,
  });
}

class GateSelectorScreen extends StatefulWidget {
  const GateSelectorScreen({super.key});

  @override
  State<GateSelectorScreen> createState() => _GateSelectorScreenState();
}

class _GateSelectorScreenState extends State<GateSelectorScreen> {
  int _selectedGateTab = 0;
  String? _selectedLane;

  static const _gateNames = ['MAIN GATE', 'SIDE GATE', 'BACK GATE'];

  static const _lanesByGate = {
    0: [
      GateLane(id: 'M1', label: 'Lane 1', status: LaneStatus.open),
      GateLane(id: 'M2', label: 'Lane 2', status: LaneStatus.waiting),
      GateLane(id: 'M3', label: 'Lane 3', status: LaneStatus.open),
      GateLane(id: 'M4', label: 'Lane 4', status: LaneStatus.blocked),
      GateLane(id: 'M5', label: 'Lane 5', status: LaneStatus.open),
      GateLane(id: 'M6', label: 'Lane 6', status: LaneStatus.waiting),
    ],
    1: [
      GateLane(id: 'S1', label: 'Lane 1', status: LaneStatus.open),
      GateLane(id: 'S2', label: 'Lane 2', status: LaneStatus.open),
      GateLane(id: 'S3', label: 'Lane 3', status: LaneStatus.blocked),
      GateLane(id: 'S4', label: 'Lane 4', status: LaneStatus.waiting),
    ],
    2: [
      GateLane(id: 'B1', label: 'Lane 1', status: LaneStatus.open),
      GateLane(id: 'B2', label: 'Lane 2', status: LaneStatus.waiting),
      GateLane(id: 'B3', label: 'Lane 3', status: LaneStatus.open),
    ],
  };

  Color _laneColor(LaneStatus status) {
    switch (status) {
      case LaneStatus.open:
        return AppColors.success;
      case LaneStatus.waiting:
        return AppColors.warning;
      case LaneStatus.blocked:
        return AppColors.error;
    }
  }

  Color _laneBg(LaneStatus status, {required bool selected}) {
    if (selected) return AppColors.primaryContainer;
    switch (status) {
      case LaneStatus.open:
        return AppColors.successContainer;
      case LaneStatus.waiting:
        return AppColors.warningContainer;
      case LaneStatus.blocked:
        return AppColors.errorContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lanes = _lanesByGate[_selectedGateTab] ?? [];
    final gateName = _gateNames[_selectedGateTab];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Entry Points'),
        centerTitle: true,
        backgroundColor: AppColors.background,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              'Society Gate Map',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 16),
          _buildGateTabs(),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _LegendDot(color: AppColors.success, label: 'Open'),
                const SizedBox(width: 16),
                _LegendDot(color: AppColors.warning, label: 'Queue'),
                const SizedBox(width: 16),
                _LegendDot(color: AppColors.error, label: 'Closed'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _EntryLabel(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.only(bottom: 16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.4,
                      ),
                      itemCount: lanes.length,
                      itemBuilder: (context, index) {
                        final lane = lanes[index];
                        final selected = _selectedLane == lane.id;
                        final isBlocked = lane.status == LaneStatus.blocked;

                        return GestureDetector(
                          onTap: isBlocked
                              ? null
                              : () => setState(() => _selectedLane = lane.id),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: _laneBg(lane.status, selected: selected),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : _laneColor(lane.status)
                                        .withValues(alpha: 0.5),
                                width: selected ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  lane.status == LaneStatus.blocked
                                      ? Icons.block
                                      : Icons.door_front_door_outlined,
                                  color: _laneColor(lane.status),
                                  size: 28,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  lane.id,
                                  style: TextStyle(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  lane.label,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                                if (selected)
                                  Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Selected',
                                      style: TextStyle(
                                        color: AppColors.textOnPrimary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: GradientButton(
              label: _selectedLane != null
                  ? 'Proceed with $_selectedLane ($gateName)'
                  : 'Select an Entry Lane',
              icon: Icons.arrow_forward_rounded,
              enabled: _selectedLane != null,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Proceeding via $_selectedLane at $gateName',
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGateTabs() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _gateNames.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = _selectedGateTab == index;
          return GestureDetector(
            onTap: () => setState(() {
              _selectedGateTab = index;
              _selectedLane = null;
            }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: selected ? AppColors.primaryGradient : null,
                color: selected ? null : AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Text(
                _gateNames[index],
                style: TextStyle(
                  color: selected
                      ? AppColors.textOnPrimary
                      : AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EntryLabel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.arrow_downward, color: AppColors.textMuted, size: 18),
          const SizedBox(height: 4),
          RotatedBox(
            quarterTurns: 3,
            child: const Text(
              'ENTRY',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
      ],
    );
  }
}
