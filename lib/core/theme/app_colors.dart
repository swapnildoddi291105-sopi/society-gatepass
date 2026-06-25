import 'package:flutter/material.dart';

/// GatePass App Color Palette
///
/// A light-theme design system built around a blue accent, soft grey surfaces,
/// and clear status semantics. Used as the single source of truth across the app.
class AppColors {
  AppColors._(); // Prevent instantiation

  // ─── Backgrounds & Surfaces ──────────────────────────────────────────────────
  /// App scaffold background — cool, soft off-white grey.
  static const Color background = Color(0xFFF4F6FA);

  /// Primary card surface — pure white.
  static const Color surface = Color(0xFFFFFFFF);

  /// Alternate surface — inputs, wells, subtle fills.
  static const Color surfaceAlt = Color(0xFFF8FAFC);

  /// Elevated/pressed surface — slightly darker than [surfaceAlt].
  static const Color surfaceElevated = Color(0xFFEEF2F7);

  // ─── Primary Accent (Blue) ───────────────────────────────────────────────────
  static const Color primary = Color(0xFF385BFF);
  static const Color primaryHover = Color(0xFF2A47D6);
  static const Color primarySoft = Color(0xFF6C8AFF);
  static const Color primaryContainer = Color(0xFFE8EEFF);

  // ─── Status Semantics ────────────────────────────────────────────────────────
  static const Color success = Color(0xFF16A34A);
  static const Color successContainer = Color(0xFFDCFCE7);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningContainer = Color(0xFFFEF3C7);

  static const Color error = Color(0xFFEF4444);
  static const Color errorContainer = Color(0xFFFEE2E2);

  static const Color info = Color(0xFF0EA5E9);
  static const Color infoContainer = Color(0xFFE0F2FE);

  // ─── Text ────────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF0F172A); // Headlines
  static const Color textSecondary = Color(0xFF475569); // Body
  static const Color textMuted = Color(0xFF94A3B8); // Labels / hints
  static const Color textOnPrimary = Color(0xFFFFFFFF); // Text on blue
  static const Color textOnSuccess = Color(0xFFFFFFFF);

  // ─── Lines ───────────────────────────────────────────────────────────────────
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);
  static const Color divider = Color(0xFFEEF2F7);

  // ─── Icon Colors ─────────────────────────────────────────────────────────────
  static const Color iconActive = Color(0xFF385BFF);
  static const Color iconInactive = Color(0xFF94A3B8);

  // ─── Gradients ───────────────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF4F6BFF), Color(0xFF2A47D6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF385BFF), Color(0xFF6C8AFF)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // ─── Gate Pass Status Helpers ────────────────────────────────────────────────
  /// Use these for gatepass-specific status chips/badges.
  static Color statusColor(GateStatus status) {
    switch (status) {
      case GateStatus.approved:
        return success;
      case GateStatus.pending:
        return warning;
      case GateStatus.denied:
        return error;
      case GateStatus.expired:
        return textMuted;
    }
  }

  static Color statusContainerColor(GateStatus status) {
    switch (status) {
      case GateStatus.approved:
        return successContainer;
      case GateStatus.pending:
        return warningContainer;
      case GateStatus.denied:
        return errorContainer;
      case GateStatus.expired:
        return surfaceAlt;
    }
  }
}

enum GateStatus { approved, pending, denied, expired }
