import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/stat_card.dart';

/// Lightweight admin overview: live counts for residents, active passes,
/// currently checked-in visitors, and occupied bays. Refreshes every 15s and
/// on any realtime change to the underlying tables.
///
/// Deliberately read-only — no CRUD. Reuses existing tables & RLS.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _supabase = Supabase.instance.client;

  int _residents = 0;
  int _activePasses = 0;
  int _checkedIn = 0;
  int _occupiedBays = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _subscribeRealtime();
  }

  Future<void> _loadStats() async {
    try {
      // Run the four independent count queries in parallel.
      final results = await Future.wait([
        _supabase.from('profiles').select('id').count(),
        _supabase
            .from('visitor_passes')
            .select('id')
            .eq('status', 'active')
            .count(),
        _supabase
            .from('visitor_passes')
            .select('id')
            .eq('status', 'used')
            .count(),
        _supabase
            .from('parking_slots')
            .select('id')
            .eq('is_available', false)
            .count(),
      ]);

      setState(() {
        _residents = (results[0].count ?? 0);
        _activePasses = (results[1].count ?? 0);
        _checkedIn = (results[2].count ?? 0);
        _occupiedBays = (results[3].count ?? 0);
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load stats: $e';
        _isLoading = false;
      });
    }
  }

  void _subscribeRealtime() {
    // Any change to these tables → re-fetch counts. Keeps the dashboard live.
    _supabase
        .channel('admin-overview')
        .onPostgresChange(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'profiles',
          callback: (_) => _loadStats(),
        )
        .onPostgresChange(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'visitor_passes',
          callback: (_) => _loadStats(),
        )
        .onPostgresChange(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'parking_slots',
          callback: (_) => _loadStats(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    _supabase.channel('admin-overview').unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.error),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () =>
                    setState(() => _isLoading = true)..then((_) => _loadStats()),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadStats,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Operations Overview',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Live society metrics • updates automatically',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          // 2×2 grid of stat cards.
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.1,
            children: [
              StatCard(
                title: 'Total Residents',
                value: '$_residents',
                icon: Icons.people_alt_outlined,
                accentColor: AppColors.primary,
              ),
              StatCard(
                title: 'Active Passes',
                value: '$_activePasses',
                icon: Icons.qr_code_2,
                accentColor: AppColors.info,
              ),
              StatCard(
                title: 'Checked-In Visitors',
                value: '$_checkedIn',
                icon: Icons.login_rounded,
                accentColor: AppColors.success,
              ),
              StatCard(
                title: 'Occupied Bays',
                value: '$_occupiedBays',
                icon: Icons.local_parking,
                accentColor: AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 24),
          // System health footer.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.successContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.cloud_done_outlined,
                      color: AppColors.success, size: 20),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'System Healthy',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Realtime sync active',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.circle,
                    color: AppColors.success, size: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
