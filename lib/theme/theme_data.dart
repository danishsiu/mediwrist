import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'molding.dart';
import 'palette.dart';
import 'tokens.dart';
import 'typography.dart';

/// Key styles: every button in the app is one of these. Each is a raised
/// face with its lip showing; held down, the face sinks onto the lip.
abstract final class MwKeys {
  /// A key in any colour. [radius] null is a stadium.
  static ButtonStyle of({
    required Color face,
    required Color legend,
    required Color lipColor,
    Color? disabledFace,
    Color? disabledLegend,
    TextStyle? textStyle,
    double? radius,
    Size minimumSize = const Size(64, Mw.keyHeight),
    EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
    BorderSide side = BorderSide.none,
  }) {
    final rest = MwKeyShape(radius: radius, lipColor: lipColor, side: side);
    bool pressed(Set<WidgetState> s) => s.contains(WidgetState.pressed);
    bool disabled(Set<WidgetState> s) => s.contains(WidgetState.disabled);
    return ButtonStyle(
      minimumSize: WidgetStatePropertyAll(minimumSize),
      // The label rides on the face: centred above the lip at rest, and
      // down with the face while it's held.
      padding: WidgetStateProperty.resolveWith((s) {
        final sink = pressed(s) ? rest.pressed.sink : 0.0;
        final lip = pressed(s) ? rest.pressed.lip : rest.lip;
        return EdgeInsets.fromLTRB(padding.left, padding.top + sink, padding.right, padding.bottom + lip);
      }),
      shape: WidgetStateProperty.resolveWith((s) {
        if (disabled(s)) return rest.copyWith(lipColor: lipColor.withValues(alpha: 0.35));
        return pressed(s) ? rest.pressed : rest;
      }),
      backgroundColor: WidgetStateProperty.resolveWith((s) => disabled(s) ? (disabledFace ?? face) : face),
      foregroundColor: WidgetStateProperty.resolveWith((s) => disabled(s) ? (disabledLegend ?? legend) : legend),
      iconColor: WidgetStateProperty.resolveWith((s) => disabled(s) ? (disabledLegend ?? legend) : legend),
      overlayColor: WidgetStateProperty.resolveWith((s) {
        if (pressed(s)) return legend.withValues(alpha: 0.08);
        if (s.contains(WidgetState.focused) || s.contains(WidgetState.hovered)) return legend.withValues(alpha: 0.06);
        return null;
      }),
      textStyle: textStyle == null ? null : WidgetStatePropertyAll(textStyle),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      animationDuration: Mw.press,
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.padded,
    );
  }

  /// The colourway's primary key.
  static ButtonStyle primary(AppPalette p) =>
      of(face: p.key, legend: p.onKey, lipColor: p.keyLip, disabledFace: p.groove, disabledLegend: p.inkFaint);

  /// A light raised key: the everyday secondary action.
  static ButtonStyle face(AppPalette p) =>
      of(face: p.face, legend: p.ink, lipColor: p.lip, disabledFace: p.face, disabledLegend: p.inkFaint);

  /// The red key: calling the wearer, and nothing else but deleting.
  static ButtonStyle danger(AppPalette p) => of(
    face: p.dangerKey,
    legend: Colors.white,
    lipColor: p.dangerLip,
    disabledFace: p.dangerKey.withValues(alpha: 0.72),
    disabledLegend: Colors.white,
  );

  /// "Mark as safe": the green key that puts the alarm out.
  static ButtonStyle safe(AppPalette p) => of(
    face: p.safeWash,
    legend: p.safeInk,
    lipColor: p.safeLip,
    disabledFace: p.safeWash,
    disabledLegend: p.safeInk,
    side: BorderSide(color: p.safe.withValues(alpha: 0.55)),
  );

  /// A key latched in the accent: Acknowledge.
  static ButtonStyle latch(AppPalette p) => of(
    face: p.accentWash,
    legend: p.onAccentWash,
    lipColor: p.accent.withValues(alpha: 0.35),
    minimumSize: const Size(64, Mw.target),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
  );

  /// A key that stays an outline until it is pressed: for the destructive
  /// action that must never look like the default.
  static ButtonStyle outlinedDanger(AppPalette p) => of(
    face: p.body,
    legend: p.bodyDangerInk,
    lipColor: p.danger.withValues(alpha: 0.4),
    side: BorderSide(color: p.danger.withValues(alpha: 0.7)),
  );
}

/// Controls set straight on the body rather than in a window: text keys in
/// the body accent, and form labels and help in the body tones. Wraps a
/// form or a row of text keys printed on the body. Words around them still
/// pick their body tones themselves.
class MwOnBody extends StatelessWidget {
  final AppPalette palette;
  final Widget child;

  const MwOnBody({super.key, required this.palette, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final theme = Theme.of(context);
    final input = theme.inputDecorationTheme;
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: input.copyWith(
          floatingLabelStyle: input.floatingLabelStyle?.copyWith(color: p.bodyAccent),
          helperStyle: input.helperStyle?.copyWith(color: p.bodyInkFaint),
          errorStyle: input.errorStyle?.copyWith(color: p.bodyDangerInk),
        ),
        textButtonTheme: TextButtonThemeData(
          style: theme.textButtonTheme.style?.copyWith(
            foregroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.disabled) ? p.bodyInkFaint : p.bodyAccent,
            ),
            iconColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.disabled) ? p.bodyInkFaint : p.bodyAccent,
            ),
            overlayColor: WidgetStatePropertyAll(p.bodyAccent.withValues(alpha: 0.10)),
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Status and navigation bars take the body's own colour, with icons that
/// invert with it so they never vanish.
SystemUiOverlayStyle mwOverlayStyle(AppPalette p, {Color? navigationBar}) {
  final base = p.body.computeLuminance() < 0.4 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
  return base.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: navigationBar ?? p.body,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: p.bodyIsDark ? Brightness.light : Brightness.dark,
  );
}

/// One theme per palette. Palettes are built once and handed out by
/// [AppPalettes], so this is keyed by identity: rebuilding a screen hands
/// Material the very same theme, rather than an equal-looking new one that
/// it would animate towards.
final Map<AppPalette, ThemeData> _themes = {};

/// The caregiver side's [ThemeData]: hands the moulding to Material's own
/// components, so a stock button, field, switch or dialog already matches
/// the screens around it.
ThemeData buildMediWristTheme(AppPalette p) => _themes[p] ??= _buildTheme(p);

ThemeData _buildTheme(AppPalette p) {
  final text = mwTextTheme(p);
  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.key,
    onPrimary: p.onKey,
    primaryContainer: p.accentWash,
    onPrimaryContainer: p.onAccentWash,
    secondary: p.accent,
    onSecondary: p.body,
    secondaryContainer: p.accentWash,
    onSecondaryContainer: p.onAccentWash,
    tertiary: p.accent,
    onTertiary: p.body,
    error: p.danger,
    onError: Colors.white,
    errorContainer: p.dangerWash,
    onErrorContainer: p.dangerInk,
    surface: p.face,
    onSurface: p.ink,
    onSurfaceVariant: p.inkSoft,
    surfaceDim: p.body,
    surfaceBright: p.face,
    surfaceContainerLowest: p.face,
    surfaceContainerLow: p.face,
    surfaceContainer: p.face,
    surfaceContainerHigh: p.face,
    surfaceContainerHighest: p.window,
    outline: p.edge,
    outlineVariant: p.hairline,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: p.ink,
    onInverseSurface: p.face,
    inversePrimary: p.accentWash,
    // Tonal elevation would tint every raised surface; the moulding
    // already says what is raised.
    surfaceTint: Colors.transparent,
  );

  final well = MwWellInputBorder(borderSide: BorderSide(color: p.edge), shade: p.shade);

  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    fontFamily: MwType.text,
    textTheme: text,
    scaffoldBackgroundColor: p.body,
    canvasColor: p.body,
    dividerColor: p.hairline,
    dividerTheme: DividerThemeData(color: p.hairline, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: p.inkSoft, size: 24),
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: InkRipple.splashFactory,
    focusColor: p.accent.withValues(alpha: 0.16),
    highlightColor: p.accent.withValues(alpha: 0.06),
    splashColor: p.accent.withValues(alpha: 0.10),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
      selectionColor: p.accent.withValues(alpha: 0.26),
      selectionHandleColor: p.accent,
    ),
    // A stock app bar is the body itself; once content scrolls beneath it,
    // a hairline marks the cut.
    appBarTheme: AppBarTheme(
      backgroundColor: p.body,
      foregroundColor: p.bodyInk,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shadowColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: text.titleLarge!.copyWith(color: p.bodyInk),
      iconTheme: IconThemeData(color: p.bodyInkSoft),
      actionsIconTheme: IconThemeData(color: p.bodyInkSoft),
      systemOverlayStyle: mwOverlayStyle(p),
    ),
    // The current tab is latched: pressed down into the bar and held there.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.body,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 76,
      indicatorColor: p.accentWash,
      indicatorShape: MwWellShape(radius: null, shade: p.shade, glint: p.glint),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(size: 24, color: states.contains(WidgetState.selected) ? p.onAccentWash : p.inkSoft),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return text.labelSmall!.copyWith(
          color: selected ? p.onAccentWash : p.bodyInkSoft,
          fontFamily: MwType.display,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(style: MwKeys.primary(p).copyWith(textStyle: WidgetStatePropertyAll(text.labelLarge))),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: MwKeys.face(p).copyWith(textStyle: WidgetStatePropertyAll(text.labelLarge)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: MwKeys.face(p).copyWith(textStyle: WidgetStatePropertyAll(text.labelLarge)),
    ),
    // A text key is a legend printed on the body: it needs no moulding.
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(Mw.target, Mw.target)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        textStyle: WidgetStatePropertyAll(text.labelLarge),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? p.inkFaint : p.accent,
        ),
        iconColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? p.inkFaint : p.accent),
        overlayColor: WidgetStatePropertyAll(p.accent.withValues(alpha: 0.08)),
      ),
    ),
    // An icon on its own is a small round key.
    iconButtonTheme: IconButtonThemeData(
      style: MwKeys.of(
        face: p.face,
        legend: p.inkSoft,
        lipColor: p.lip,
        radius: 999,
        // A small key, padded out to a full touch target.
        minimumSize: const Size(40, 40),
        padding: const EdgeInsets.all(8),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.disabled)) return p.hairline;
        return s.contains(WidgetState.selected) ? p.onKey : p.face;
      }),
      trackColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.disabled)) return p.groove;
        return s.contains(WidgetState.selected) ? p.key : p.groove;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.transparent : p.edge,
      ),
      thumbIcon: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Icon(Icons.check_rounded, color: p.key, size: 16) : null,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.window,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      labelStyle: text.bodyMedium,
      floatingLabelStyle: text.bodyMedium!.copyWith(color: p.accent, fontWeight: FontWeight.w500),
      hintStyle: text.bodyMedium!.copyWith(color: p.inkFaint),
      helperStyle: text.bodySmall,
      errorStyle: text.bodySmall!.copyWith(color: p.dangerInk),
      prefixIconColor: p.inkSoft,
      suffixIconColor: p.inkSoft,
      border: well,
      enabledBorder: well,
      focusedBorder: well.copyWith(borderSide: BorderSide(color: p.accent, width: 2)),
      errorBorder: well.copyWith(borderSide: BorderSide(color: p.danger)),
      focusedErrorBorder: well.copyWith(borderSide: BorderSide(color: p.danger, width: 2)),
      disabledBorder: well.copyWith(borderSide: BorderSide(color: p.hairline)),
    ),
    // A dialog is a panel over a scrim: the face tone and a hairline edge.
    // It isn't a key, so it has no lip, and it casts no shadow.
    dialogTheme: DialogThemeData(
      backgroundColor: p.face,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: Mw.radius(Mw.panelRadius), side: BorderSide(color: p.hairline)),
      titleTextStyle: text.headlineSmall,
      contentTextStyle: text.bodyMedium,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    ),
    // The account menu is a panel like a dialog: face tone, hairline, no shadow.
    popupMenuTheme: PopupMenuThemeData(
      color: p.face,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: Mw.radius(Mw.chipRadius), side: BorderSide(color: p.hairline)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.ink,
      contentTextStyle: text.bodyMedium!.copyWith(color: p.face),
      actionTextColor: p.accentWash,
      shape: RoundedRectangleBorder(borderRadius: Mw.radius(Mw.chipRadius)),
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(Mw.gutter, 0, Mw.gutter, 12),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.accent,
      linearTrackColor: p.groove,
      circularTrackColor: Colors.transparent,
    ),
    badgeTheme: BadgeThemeData(backgroundColor: p.danger, smallSize: 10),
    listTileTheme: ListTileThemeData(
      iconColor: p.inkSoft,
      textColor: p.ink,
      titleTextStyle: text.titleMedium,
      subtitleTextStyle: text.bodySmall,
      minVerticalPadding: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minLeadingWidth: 24,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: p.ink, borderRadius: Mw.radius(Mw.chipRadius)),
      textStyle: text.bodySmall!.copyWith(color: p.face),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(p.edge.withValues(alpha: 0.6)),
      radius: const Radius.circular(4),
      thickness: const WidgetStatePropertyAll(4),
    ),
  );
}
