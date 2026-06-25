import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/services/notification_service.dart';
import 'features/auth/screens/login_screen.dart';
import 'core/theme/app_theme.dart';

/// Supabase credentials — MUST be provided via --dart-define.
///
///   flutter run \
///     --dart-define=SUPABASE_URL=https://your-project.supabase.co \
///     --dart-define=SUPABASE_PUBLISHABLE_KEY=your-anon-key
///
/// For CI/production, set these in your pipeline environment variables.
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseKey,
    );
  } catch (e) {
    debugPrint('Supabase initialization failed: $e');
  }

  // ── Firebase Cloud Messaging (push notifications) ──────────────────────────
  // Best-effort init — if Firebase isn't configured yet this is a no-op and
  // the app continues normally. Once google-services.json / GoogleService-Info.plist
  // are added, FCM tokens will be captured automatically.
  await NotificationService.instance.init();

  runApp(const ProviderScope(child: GatePassApp()));
}

class GatePassApp extends ConsumerWidget {
  const GatePassApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'GatePass App',
      debugShowCheckedModeBanner: false,

      theme: AppTheme.lightTheme,

      home: const LoginScreen(),
    );
  }
}
