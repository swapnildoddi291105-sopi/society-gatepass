import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final GateStatus status;

  const StatusBadge({super.key, required this.status});

  String get _label {
    switch (status) {
      case GateStatus.approved:
        return 'Approved';
      case GateStatus.pending:
        return 'Pending';
      case GateStatus.denied:
        return 'Denied';
      case GateStatus.expired:
        return 'Expired';
    }
  }

  IconData get _icon {
    switch (status) {
      case GateStatus.approved:
        return Icons.check_circle_rounded;
      case GateStatus.pending:
        return Icons.access_time_rounded;
      case GateStatus.denied:
        return Icons.cancel_rounded;
      case GateStatus.expired:
        return Icons.timer_off_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.statusContainerColor(status),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 13, color: AppColors.statusColor(status)),
          const SizedBox(width: 5),
          Text(
            _label,
            style: TextStyle(
              color: AppColors.statusColor(status),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
