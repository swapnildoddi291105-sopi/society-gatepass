import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/gradient_button.dart';
import '../models/gate_pass.dart';
import '../widgets/status_badge.dart';

class PassDetailScreen extends StatefulWidget {
  final GatePass pass;

  const PassDetailScreen({super.key, required this.pass});

  @override
  State<PassDetailScreen> createState() => _PassDetailScreenState();
}

class _PassDetailScreenState extends State<PassDetailScreen> {
  late GateStatus _status;

  @override
  void initState() {
    super.initState();
    _status = widget.pass.status;
  }

  GatePass get pass => widget.pass;

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('dd MMM yyyy\nh:mm a').format(dt);
  }

  void _copyPassId() {
    Clipboard.setData(ClipboardData(text: pass.displayId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pass ID copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Gate Pass Details'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPassIdRow(),
            const SizedBox(height: 12),
            StatusBadge(status: _status),
            const SizedBox(height: 20),
            _buildLocationCard(),
            const SizedBox(height: 8),
            _buildTimeCard(),
            const SizedBox(height: 8),
            _buildDetailsCard(),
            if (pass.vehicleNumber != null) ...[
              const SizedBox(height: 8),
              _buildInfoTile(
                icon: Icons.directions_car_outlined,
                title: 'Vehicle Number',
                value: pass.vehicleNumber!,
              ),
            ],
            if (pass.guardName != null) ...[
              const SizedBox(height: 8),
              _buildInfoTile(
                icon: Icons.security_outlined,
                title: 'Approved By',
                value: pass.guardName!,
              ),
            ],
            const SizedBox(height: 24),
            _buildActionButtons(),
            const SizedBox(height: 16),
            Center(
              child: TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.report_problem_outlined, size: 18),
                label: const Text('Report Issue'),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPassIdRow() {
    return Row(
      children: [
        Text('Pass ID', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(width: 8),
        Text(
          pass.displayId,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: _copyPassId,
          icon: const Icon(Icons.copy_rounded, size: 20),
          color: AppColors.primary,
          tooltip: 'Copy Pass ID',
        ),
      ],
    );
  }

  Widget _buildLocationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
              const Icon(Icons.person_outline, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pass.visitorName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.phone_outlined, color: AppColors.textMuted, size: 16),
              const SizedBox(width: 8),
              Text(
                '+91 ${pass.mobile.replaceAllMapped(RegExp(r'(\d{5})(\d{5})'), (m) => '${m[1]} ${m[2]}')}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pass.flatDisplay,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (pass.hostName != null)
                      Text(
                        'Host: ${pass.hostName}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              pass.purpose,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TimeColumn(
              label: 'Entry Time',
              value: _formatDateTime(pass.entryTime),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.arrow_forward_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          Expanded(
            child: _TimeColumn(
              label: 'Exit Time',
              value: _formatDateTime(pass.exitTime),
              alignEnd: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _DetailRow(
            icon: Icons.badge_outlined,
            title: 'Visitor',
            subtitle: pass.visitorName,
            onTap: () {},
          ),
          const Divider(color: AppColors.divider, height: 1, indent: 56),
          _DetailRow(
            icon: Icons.apartment_outlined,
            title: 'Flat / Unit',
            subtitle: pass.flatDisplay,
            onTap: () {},
          ),
          if (pass.validUntil != null) ...[
            const Divider(color: AppColors.divider, height: 1, indent: 56),
            _DetailRow(
              icon: Icons.timer_outlined,
              title: 'Valid Until',
              subtitle: DateFormat('dd MMM yyyy, h:mm a').format(pass.validUntil!),
              onTap: () {},
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.bodySmall),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    switch (_status) {
      case GateStatus.pending:
        return Column(
          children: [
            GradientButton(
              label: 'Approve Entry',
              icon: Icons.check_circle_outline,
              onTap: () => setState(() => _status = GateStatus.approved),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => setState(() => _status = GateStatus.denied),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Deny'),
              ),
            ),
          ],
        );
      case GateStatus.approved:
        return GradientButton(
          label: 'Mark as Exited',
          icon: Icons.logout_rounded,
          onTap: () => setState(() => _status = GateStatus.expired),
        );
      case GateStatus.denied:
      case GateStatus.expired:
        return GradientButton(
          label: 'View Details',
          icon: Icons.visibility_outlined,
          onTap: () {},
        );
    }
  }
}

class _TimeColumn extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;

  const _TimeColumn({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DetailRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
