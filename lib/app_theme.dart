import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// MediWrist design tokens — one place to look for color, type, and
/// motion decisions instead of scattered magic numbers per screen.
class AppColors {
  // Brand — unified across patient AND admin views (previously the
  // admin dashboard ran a separate cyan accent, which read as a
  // different product from the same login screen).
  static const violet = Color(0xFF8A3FFC);
  static const violetSoft = Color(0xFFF0EDFF);
  static const violetMist = Color(0xFFE8E5FF);
  static const violetMistDeep = Color(0xFFD6D1FF);

  static const midnight = Color(0xFF1E1B4B);
  static const slate = Color(0xFF6E6A9A);
  static const slateLight = Color(0xFF8B85B2);

  static const safe = Color(0xFF00B074);
  static const danger = Color(0xFFFF5B5B);
  static const dangerSoft = Color(0xFFFFEBEB);
  static const warning = Color(0xFFFFA53E);

  // Admin dashboard dark surface tokens — scoped to the admin section
  // only; the patient app keeps the light violet theme above.
  static const adminBg = Color(0xFF0D0B1A);
  static const adminBgAlt = Color(0xFF171331);
  static const adminSurface = Color(0xFF1C1836);
  static const adminSurfaceAlt = Color(0xFF262047);
  static const adminBorder = Color(0xFF322C5C);
  static const adminTextPrimary = Color(0xFFF3F1FF);
  static const adminTextSecondary = Color(0xFFA7A0D6);
  static const adminTextMuted = Color(0xFF716B9E);
}

class AppText {
  static TextTheme get theme => TextTheme(
    // Headline/display — Sora, used for page titles and the big
    // vitals numbers. Slightly tightened letter-spacing gives it a
    // more considered, less "default app" feel.
    headlineLarge: GoogleFonts.sora(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      color: AppColors.midnight,
    ),
    headlineMedium: GoogleFonts.sora(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      color: AppColors.midnight,
    ),
    titleLarge: GoogleFonts.sora(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: AppColors.midnight,
    ),
    // Body — Inter, tabular figures so live vitals numbers don't
    // jitter in width as they update.
    bodyLarge: GoogleFonts.inter(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      color: AppColors.midnight,
    ),
    bodyMedium: GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: AppColors.slate,
    ),
    labelSmall: GoogleFonts.inter(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
      color: AppColors.slateLight,
    ),
  );

  /// The same type scale as [theme], recolored for a given appearance.
  /// Used for the app-wide MaterialApp textTheme so that any Text widget
  /// which *doesn't* set its own color still lands on a readable tone in
  /// dark mode, instead of inheriting the light theme's near-black.
  static TextTheme themeFor({
    required Color foreground,
    required Color slate,
    required Color slateLight,
  }) {
    final base = theme;
    return base.copyWith(
      headlineLarge: base.headlineLarge!.copyWith(color: foreground),
      headlineMedium: base.headlineMedium!.copyWith(color: foreground),
      titleLarge: base.titleLarge!.copyWith(color: foreground),
      bodyLarge: base.bodyLarge!.copyWith(color: foreground),
      bodyMedium: base.bodyMedium!.copyWith(color: slate),
      labelSmall: base.labelSmall!.copyWith(color: slateLight),
    );
  }

  /// Big live numbers (heart rate, SpO2, etc.) — Sora with tabular
  /// figures so digits don't shift width as values update in real time.
  static TextStyle vitalNumber({Color color = AppColors.midnight, double size = 36}) {
    return GoogleFonts.sora(
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}