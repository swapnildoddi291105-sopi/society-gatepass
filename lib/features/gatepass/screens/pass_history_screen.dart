import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../models/gate_pass.dart';
import '../widgets/pass_card.dart';
import 'pass_detail_screen.dart';

class PassHistoryScreen extends StatelessWidget {
  const PassHistoryScreen({super.key});

  void _openDetail(BuildContext context, GatePass pass) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PassDetailScreen(pass: pass)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: const Text('Gate Pass History'),
          centerTitle: true,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: AppColors.textOnPrimary,
                unselectedLabelColor: AppColors.textSecondary,
                dividerHeight: 0,
                labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                unselectedLabelStyle:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                tabs: const [
                  Tab(text: 'Active'),
                  Tab(text: 'History'),
                  Tab(text: 'Denied'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            _PassList(
              passes: GatePass.samplePasses
                  .where((p) =>
                      p.status == GateStatus.approved ||
                      p.status == GateStatus.pending)
                  .toList(),
              onTap: (p) => _openDetail(context, p),
            ),
            _PassList(
              passes: GatePass.samplePasses
                  .where((p) => p.status == GateStatus.expired)
                  .toList(),
              onTap: (p) => _openDetail(context, p),
            ),
            _PassList(
              passes: GatePass.samplePasses
                  .where((p) => p.status == GateStatus.denied)
                  .toList(),
              onTap: (p) => _openDetail(context, p),
              emptyMessage: 'No denied passes',
              emptyIcon: Icons.block_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _PassList extends StatelessWidget {
  final List<GatePass> passes;
  final void Function(GatePass) onTap;
  final String emptyMessage;
  final IconData emptyIcon;

  const _PassList({
    required this.passes,
    required this.onTap,
    this.emptyMessage = 'No passes found',
    this.emptyIcon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    if (passes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(emptyIcon, size: 64, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 100),
      itemCount: passes.length,
      itemBuilder: (context, index) {
        final pass = passes[index];
        return PassCard(pass: pass, onTap: () => onTap(pass));
      },
    );
  }
}
