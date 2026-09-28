// Admin console only. The caregiver side moved to the Base Station system in
// lib/theme/ (2026-09-24); these Call Light files were kept here, unchanged, so
// the admin redesign built on them keeps working. Don't import them from caregiver code.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme_palette.dart';

/// Type, spacing, shape and motion for the caregiver screens, and the
/// [ThemeData] that hands them to Material's own components — so a stock
/// switch, dialog or navigation bar already speaks the call-light system
/// instead of needing a custom look per screen.
abstract final class Care {
  /// Atkinson Hyperlegible Next, designed with the Braille Institute for
  /// low-vision readers: distinct letterforms (Il1, O0, rn/m) matter when a
  /// caregiver of any age reads a phone number or an alert at a glance.
  static const String textFamily = 'AtkinsonHyperlegibleNext';

  /// Its monospaced cut, for measurements only — live readings, the
  /// countdown, timestamps — so digits hold their width as values update.
  static const String figureFamily = 'AtkinsonHyperlegibleMono';

  // One 4dp spacing rhythm for every screen.
  static const double gutter = 16;
  static const double stackGap = 12;
  static const double sectionGap = 28;

  static const Radius plateCorner = Radius.circular(18);
  static const BorderRadius plateRadius = BorderRadius.all(plateCorner);
  static const BorderRadius controlRadius = BorderRadius.all(Radius.circular(14));

  /// Square tiles (the brand tile, the profile initial) round in
  /// proportion to their size, so a small tile and a large one read as the
  /// same shape.
  static BorderRadius tileRadius(double size) => BorderRadius.circular(size * 0.28);

  /// Page padding shared by every tab body.
  static const EdgeInsets page = EdgeInsets.fromLTRB(gutter, 8, gutter, 32);

  // Motion. Lamps fade like light, not like UI chrome.
  static const Duration lampFade = Duration(milliseconds: 240);
  static const Duration fadeThrough = Duration(milliseconds: 300);
  static const Duration breath = Duration(milliseconds: 1600);

  /// True when Android's "Remove animations" is on. Breathing lamps and
  /// transitions then become steady states and instant cuts.
  static bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// A live reading, countdown or timestamp in the figure face.
  static TextStyle figure(AppPalette p, {double size = 44, FontWeight weight = FontWeight.w600, Color? color}) {
    return TextStyle(
      fontFamily: figureFamily,
      fontSize: size,
      fontWeight: weight,
      height: 1.0,
      // Just under the -0.04em floor at hero size; tightens the Mono's
      // generous sidebearings without letting digits touch.
      letterSpacing: size >= 28 ? -size * 0.035 : 0,
      color: color ?? p.ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

/// The Material type scale, set in Atkinson. Screens pick a role; they
/// never hand-pick a size.
TextTheme careTextTheme(AppPalette p) {
  TextStyle s(double size, double height, FontWeight weight, Color color, [double tracking = 0]) {
    return TextStyle(
      fontFamily: Care.textFamily,
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      color: color,
      letterSpacing: tracking,
    );
  }

  return TextTheme(
    displaySmall: s(36, 42, FontWeight.w800, p.ink, -0.6),
    headlineMedium: s(28, 34, FontWeight.w800, p.ink, -0.4),
    headlineSmall: s(24, 30, FontWeight.w800, p.ink, -0.3),
    titleLarge: s(20, 26, FontWeight.w700, p.ink, -0.2),
    titleMedium: s(17, 23, FontWeight.w700, p.ink),
    titleSmall: s(15, 20, FontWeight.w700, p.ink),
    bodyLarge: s(16, 24, FontWeight.w400, p.ink),
    bodyMedium: s(15, 22, FontWeight.w400, p.inkSoft),
    bodySmall: s(13.5, 19, FontWeight.w400, p.inkFaint),
    labelLarge: s(16, 20, FontWeight.w700, p.ink),
    labelMedium: s(13, 16, FontWeight.w700, p.inkSoft),
    labelSmall: s(12, 16, FontWeight.w700, p.inkFaint, 0.2),
  );
}

/// Status and navigation bars take the screen's own ground, with icons
/// that invert with the theme so they never vanish into it.
SystemUiOverlayStyle careOverlayStyle(AppPalette p, {Color? navigationBar, bool onBand = false}) {
  // Status icons contrast with whatever they sit on: the band (pale by
  // day, deep by night) or the wall.
  final behind = onBand ? p.band : p.canvas;
  final base = behind.computeLuminance() < 0.4 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
  return base.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: navigationBar ?? p.canvas,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: p.isDark ? Brightness.light : Brightness.dark,
  );
}

ThemeData buildCareTheme(AppPalette p) {
  final text = careTextTheme(p);
  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.zone,
    onPrimary: p.onZone,
    primaryContainer: p.lens,
    onPrimaryContainer: p.onLens,
    secondary: p.zone,
    onSecondary: p.onZone,
    secondaryContainer: p.lens,
    onSecondaryContainer: p.onLens,
    tertiary: p.zoneDeep,
    onTertiary: p.onZone,
    error: p.danger,
    onError: Colors.white,
    errorContainer: p.dangerWash,
    onErrorContainer: p.dangerInk,
    surface: p.plate,
    onSurface: p.ink,
    onSurfaceVariant: p.inkSoft,
    surfaceDim: p.canvas,
    surfaceBright: p.plate,
    surfaceContainerLowest: p.plate,
    surfaceContainerLow: p.plate,
    surfaceContainer: p.plate,
    surfaceContainerHigh: p.plate,
    surfaceContainerHighest: p.sunk,
    outline: p.edge,
    outlineVariant: p.hairline,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: p.ink,
    onInverseSurface: p.plate,
    inversePrimary: p.lens,
    // Tonal elevation would wash every lifted surface in the ward color;
    // plates are already one opaque step above the wall.
    surfaceTint: Colors.transparent,
  );

  final controlShape = const RoundedRectangleBorder(borderRadius: Care.controlRadius);
  final disabledFill = p.sunk;
  final disabledInk = p.inkFaint;

  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    fontFamily: Care.textFamily,
    textTheme: text,
    scaffoldBackgroundColor: p.canvas,
    canvasColor: p.canvas,
    dividerColor: p.hairline,
    dividerTheme: DividerThemeData(color: p.hairline, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: p.inkSoft, size: 24),
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    focusColor: p.zone.withValues(alpha: 0.14),
    highlightColor: p.zone.withValues(alpha: 0.06),
    splashColor: p.zone.withValues(alpha: 0.10),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.zone,
      selectionColor: p.zone.withValues(alpha: 0.26),
      selectionHandleColor: p.zone,
    ),
    // The top bar is the head of the ward band: ward color, with the page
    // title as its sign.
    appBarTheme: AppBarTheme(
      backgroundColor: p.band,
      foregroundColor: p.onBand,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      // A shade appears only once plates slide under the bar, so the
      // resting band reads as one continuous stripe.
      scrolledUnderElevation: 2,
      shadowColor: Colors.black.withValues(alpha: p.isDark ? 0.6 : 0.3),
      centerTitle: false,
      titleTextStyle: text.titleLarge!.copyWith(color: p.onBand),
      iconTheme: IconThemeData(color: p.onBand),
      actionsIconTheme: IconThemeData(color: p.onBand),
      systemOverlayStyle: careOverlayStyle(p, navigationBar: p.plate, onBand: true),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.plate,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      indicatorColor: p.lens,
      indicatorShape: const StadiumBorder(),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(size: 24, color: states.contains(WidgetState.selected) ? p.onLens : p.inkSoft),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return text.labelMedium!.copyWith(
          color: selected ? p.ink : p.inkSoft,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
        shape: WidgetStatePropertyAll(controlShape),
        textStyle: WidgetStatePropertyAll(text.labelLarge),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? disabledFill : p.zone,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? disabledInk : p.onZone,
        ),
        overlayColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.pressed)) return p.onZone.withValues(alpha: 0.12);
          if (s.contains(WidgetState.focused) || s.contains(WidgetState.hovered)) {
            return p.onZone.withValues(alpha: 0.08);
          }
          return null;
        }),
        elevation: const WidgetStatePropertyAll(0),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
        shape: WidgetStatePropertyAll(controlShape),
        textStyle: WidgetStatePropertyAll(text.labelLarge),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? disabledInk : p.ink),
        side: WidgetStateProperty.resolveWith(
          (s) => BorderSide(color: s.contains(WidgetState.disabled) ? p.hairline : p.edge),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
        shape: WidgetStatePropertyAll(controlShape),
        textStyle: WidgetStatePropertyAll(text.labelLarge!.copyWith(fontSize: 15)),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? disabledInk : p.zone,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        foregroundColor: WidgetStatePropertyAll(p.inkSoft),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      selectedIcon: const Icon(Icons.check_rounded, size: 18),
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        textStyle: WidgetStatePropertyAll(text.labelMedium!.copyWith(fontSize: 14)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.lens : p.plate),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onLens : p.inkSoft,
        ),
        iconColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.onLens : p.inkSoft),
        side: WidgetStatePropertyAll(BorderSide(color: p.edge)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.disabled)) return p.hairline;
        return s.contains(WidgetState.selected) ? p.onZone : p.edge;
      }),
      trackColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.disabled)) return p.sunk;
        return s.contains(WidgetState.selected) ? p.zone : p.sunk;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.transparent : p.edge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.plate,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: text.bodyMedium,
      floatingLabelStyle: text.bodyMedium!.copyWith(color: p.zone, fontWeight: FontWeight.w700),
      hintStyle: text.bodyMedium!.copyWith(color: p.inkFaint),
      helperStyle: text.bodySmall,
      errorStyle: text.bodySmall!.copyWith(color: p.dangerInk),
      prefixIconColor: p.inkSoft,
      suffixIconColor: p.inkSoft,
      border: OutlineInputBorder(
        borderRadius: Care.controlRadius,
        borderSide: BorderSide(color: p.edge),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: Care.controlRadius,
        borderSide: BorderSide(color: p.edge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: Care.controlRadius,
        borderSide: BorderSide(color: p.zone, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: Care.controlRadius,
        borderSide: BorderSide(color: p.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: Care.controlRadius,
        borderSide: BorderSide(color: p.danger, width: 2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: Care.controlRadius,
        borderSide: BorderSide(color: p.hairline),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.plate,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: p.isDark ? 0.6 : 0.25),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(26)),
        side: BorderSide(color: p.hairline),
      ),
      titleTextStyle: text.headlineSmall,
      contentTextStyle: text.bodyMedium,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.ink,
      contentTextStyle: text.bodyMedium!.copyWith(color: p.plate, fontWeight: FontWeight.w600),
      actionTextColor: p.lens,
      shape: const RoundedRectangleBorder(borderRadius: Care.controlRadius),
      elevation: 2,
      insetPadding: const EdgeInsets.fromLTRB(Care.gutter, 0, Care.gutter, 12),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.zone,
      linearTrackColor: p.sunk,
      circularTrackColor: Colors.transparent,
    ),
    badgeTheme: BadgeThemeData(backgroundColor: p.danger, smallSize: 10),
    listTileTheme: ListTileThemeData(
      iconColor: p.inkSoft,
      textColor: p.ink,
      titleTextStyle: text.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
      subtitleTextStyle: text.bodySmall,
      minVerticalPadding: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minLeadingWidth: 24,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: p.ink, borderRadius: const BorderRadius.all(Radius.circular(8))),
      textStyle: text.bodySmall!.copyWith(color: p.plate),
    ),
  );
}
