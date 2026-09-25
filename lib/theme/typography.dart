import 'package:flutter/material.dart';
import 'palette.dart';

/// The two faces, both from Google Fonts and bundled in assets/fonts so the
/// app reads correctly on first launch with no connection.
///
/// - Rubik carries everything moulded into the unit: page titles, the
///   status headline, key legends, window legends and every figure. Its
///   softened corners read like lettering pressed into plastic.
/// - Public Sans carries everything written: explanations, values, captions,
///   what the caregiver types. It was drawn for public-service forms and
///   stays plain at small sizes.
abstract final class MwType {
  static const String display = 'Rubik';
  static const String text = 'PublicSans';

  /// A measured number: a live reading, a trend figure, the countdown.
  /// Tabular figures, so digits hold their width as values update.
  static TextStyle figure(AppPalette p, {double size = 40, FontWeight weight = FontWeight.w500, Color? color}) {
    return TextStyle(
      fontFamily: display,
      fontSize: size,
      fontWeight: weight,
      height: size >= 32 ? 1.05 : 1.2,
      // A slight tightening at display size only.
      letterSpacing: size >= 32 ? -size * 0.015 : 0,
      color: color ?? p.ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// The unit beside a figure ("bpm", "%"), set on the figure's baseline:
  /// a quiet note, so the number carries the reading.
  static TextStyle unit(AppPalette p, {Color? color}) {
    return TextStyle(
      fontFamily: text,
      fontSize: 15,
      fontWeight: FontWeight.w500,
      height: 1.2,
      color: color ?? p.inkFaint,
    );
  }

  /// Google's sign-in button label. Google's branding guidelines ask for
  /// Roboto Medium on this one control; everything around it stays ours.
  static const TextStyle googleButtonLabel = TextStyle(fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w500);
}

/// The caregiver type scale. Screens pick a role; they never pick a size,
/// weight or family by hand, and a `copyWith` on a role changes its color.
///
/// Weights: 400 to read, 500 for legends, values and figures, 600 for
/// titles. The fall headline alone is 700 ([MwTextRoles.criticalHeadline]).
TextTheme mwTextTheme(AppPalette p) {
  TextStyle moulded(double size, double line, FontWeight weight, Color color) => TextStyle(
    fontFamily: MwType.display,
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    color: color,
    letterSpacing: 0,
  );
  TextStyle written(double size, double line, FontWeight weight, Color color) => TextStyle(
    fontFamily: MwType.text,
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    color: color,
    letterSpacing: 0,
  );

  return TextTheme(
    // The status headline: "All Clear", "Heart Rate High", "Fall Detected".
    headlineMedium: moulded(28, 34, FontWeight.w600, p.ink),
    // Dialog titles, the product name on sign-in, the patient's name.
    headlineSmall: moulded(22, 28, FontWeight.w600, p.ink),
    // The page title in the top bar.
    titleLarge: moulded(24, 30, FontWeight.w600, p.ink),
    // A written value: profile fields, settings rows, choices.
    titleMedium: written(16, 22, FontWeight.w500, p.ink),
    // A window's legend: "Heart rate", "Battery", an open alert.
    titleSmall: moulded(16, 21, FontWeight.w500, p.ink),
    // What the caregiver types.
    bodyLarge: written(16, 24, FontWeight.w400, p.ink),
    // Explanations and supporting lines.
    bodyMedium: written(15, 21, FontWeight.w400, p.inkSoft),
    // Captions: ranges, timestamps, field help.
    bodySmall: written(13, 18, FontWeight.w400, p.inkFaint),
    // Key legends.
    labelLarge: moulded(16, 20, FontWeight.w500, p.ink),
    // Section legends and the status words under a reading.
    labelMedium: moulded(14, 18, FontWeight.w500, p.inkSoft),
    // The smallest print: chart axes, nav labels, countdown steps.
    labelSmall: written(12, 16, FontWeight.w500, p.inkFaint),
  );
}

/// The one role the Material scale has no slot for.
extension MwTextRoles on TextTheme {
  /// The fall headline: the only 700 in the app, so an emergency outweighs
  /// everything else on the screen.
  TextStyle get criticalHeadline => headlineMedium!.copyWith(fontWeight: FontWeight.w700);
}
