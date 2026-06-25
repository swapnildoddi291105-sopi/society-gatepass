import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service that captures the device's FCM token and uploads it to the
/// authenticated user's `profiles.fcm_token` column so push notifications
/// can be targeted per-resident from Supabase Edge Functions or cron.
///
/// Gracefully no-ops if Firebase is not configured (missing google-services
/// files). Run `firebase init` and add the config files to activate.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  /// Call once from main() after Supabase.initialize.
  Future<void> init() async {
    try {
      final messaging = FirebaseMessaging.instance;

      // Request permission (iOS requires explicit grant).
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      // Foreground handler: shows heads-up notification in-app.
      FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
        debugPrint('📬 FCM foreground: ${msg.notification?.title}');
      });

      // Capture and persist the token.
      final token = await messaging.getToken();
      if (token != null) await _upsertToken(token);

      // Listen for token refreshes (after reinstall, etc.).
      messaging.onTokenRefresh.listen(_upsertToken);
    } catch (e) {
      // Firebase not configured → skip. App works fine without push.
      debugPrint('FCM init skipped: $e');
    }
  }

  Future<void> _upsertToken(String token) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client.from('profiles').update({
        'fcm_token': token,
      }).eq('id', user.id);
    } catch (e) {
      debugPrint('Failed to save FCM token: $e');
    }
  }
}
