import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'parking_slot_screen.dart';
import 'guard_dashboard_screen.dart';
import '../../auth/screens/login_screen.dart';
import '../../../core/theme/app_colors.dart';

/// Reads the authenticated user's role from `profiles.role` and routes to the
/// correct dashboard. Role matching is intentionally permissive so it works
/// whether the DB stores 'security', 'guard', etc.
class HomeRouterScreen extends StatefulWidget {
  const HomeRouterScreen({super.key});

  @override
  State<HomeRouterScreen> createState() => _HomeRouterScreenState();
}

class _HomeRouterScreenState extends State<HomeRouterScreen> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  String _userRole = 'resident';
  String? _userName;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        _redirectToLogin();
        return;
      }

      final data = await _supabase
          .from('profiles')
          .select('role, full_name')
          .eq('id', user.id)
          .maybeSingle();

      if (data != null) {
        setState(() {
          _userRole = (data['role'] ?? 'resident').toString().toLowerCase().trim();
          _userName = data['full_name'] as String?;
        });
      }
      // Helpful for debugging role mismatches.
      debugPrint('➡️  HomeRouter: resolved role = "$_userRole"');
    } catch (e) {
      debugPrint('Error fetching role: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _redirectToLogin() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _handleGlobalLogout() async {
    await _supabase.auth.signOut();
    if (mounted) _redirectToLogin();
  }

  /// Normalized role bucketing so different DB spellings all route correctly.
  bool get _isSecurity =>
      _userRole == 'security' || _userRole == 'guard' || _userRole == 'guard1';
  bool get _isAdmin => _userRole == 'admin';

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final name = _userName ?? 'User';

    if (_isSecurity) {
      return _ScaffoldShell(
        title: 'Security Dashboard',
        subtitle: 'Welcome, $name',
        onLogout: _handleGlobalLogout,
        child: const GuardDashboardScreen(),
      );
    }

    if (_isAdmin) {
      return _ScaffoldShell(
        title: 'Admin Panel',
        subtitle: 'Welcome, $name',
        onLogout: _handleGlobalLogout,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Admin dashboard — coming soon.\n\nResidents & security flows are ready.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
        ),
      );
    }

    // Default: Resident
    return _ScaffoldShell(
      title: 'GatePass',
      subtitle: 'Welcome, $name',
      onLogout: _handleGlobalLogout,
      child: const ParkingSlotScreen(),
    );
  }
}

class _ScaffoldShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onLogout;
  final Widget child;

  const _ScaffoldShell({
    required this.title,
    required this.subtitle,
    required this.onLogout,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: onLogout,
          ),
        ],
      ),
      body: child,
    );
  }
}
