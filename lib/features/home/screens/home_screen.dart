import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../gatepass/models/gate_pass.dart';
import '../../gatepass/screens/create_pass_screen.dart';
import '../../gatepass/screens/pass_detail_screen.dart';
import '../../gatepass/widgets/pass_card.dart';
import '../../gatepass/widgets/visitor_type_selector.dart';
import '../../../shared/widgets/stat_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  VisitorType _selectedType = VisitorType.visitor;

  static const _guardName = 'Rajesh Kumar';

  List<GatePass> get _recentPasses => GatePass.samplePasses.take(5).toList();

  int get _todayEntries => 128;
  int get _pendingCount =>
      GatePass.samplePasses.where((p) => p.status == GateStatus.pending).length;
  int get _deniedCount =>
      GatePass.samplePasses.where((p) => p.status == GateStatus.denied).length;

  void _openPassDetail(GatePass pass) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PassDetailScreen(pass: pass)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 28),
                    Text(
                      'Society Gate Manager',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Manage visitor entry & exit',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    VisitorTypeSelector(
                      selected: _selectedType,
                      onChanged: (type) => setState(() => _selectedType = type),
                    ),
                    const SizedBox(height: 24),
                    _buildStatRow(),
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recent Activity',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        TextButton(
                          onPressed: () {},
                          child: const Text('See All'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final pass = _recentPasses[index];
                  return PassCard(
                    pass: pass,
                    onTap: () => _openPassDetail(pass),
                  );
                },
                childCount: _recentPasses.length,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => CreatePassScreen.show(context),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        icon: const Icon(Icons.add),
        label: const Text(
          'New Gate Pass',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: const Icon(
            Icons.person,
            color: AppColors.textOnPrimary,
            size: 26,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, $_guardName \u{1F64F}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                'Security Guard',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(
                Icons.notifications_outlined,
                color: AppColors.textPrimary,
                size: 22,
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatRow() {
    return Row(
      children: [
        Expanded(
          child: StatCard(
            title: "Today's Entries",
            value: '$_todayEntries',
            icon: Icons.login_rounded,
            accentColor: AppColors.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: StatCard(
            title: 'Pending',
            value: '$_pendingCount',
            icon: Icons.hourglass_top_rounded,
            accentColor: AppColors.warning,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: StatCard(
            title: 'Denied',
            value: '$_deniedCount',
            icon: Icons.block_rounded,
            accentColor: AppColors.error,
          ),
        ),
      ],
    );
  }
}
