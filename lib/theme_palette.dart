import 'package:flutter/material.dart';
import 'app_theme.dart';

/// One fully-resolved color identity for the patient-facing side of the
/// app — the combination of a color theme (hue) and a brightness mode
/// (light/dark), picked independently in Profile → Appearance.
/// `AppColors`/`AppText` (app_theme.dart) are left untouched — the Admin
/// section keeps reading those directly and is unaffected by this file.
class AppPalette {
  final String id; // hue id: 'violet' | 'haiti' | 'sky' | 'ruby'
  final String label;
  final bool isDark;

  final Color primary;
  final Color primaryDeep;
  final Color primarySoft;
  final Color primaryMist;
  final Color primaryMistDeep;

  final Color foreground;
  final Color slate;
  final Color slateLight;

  // Semantic status colors. The hues stay recognisably red/green/amber in
  // both modes so alert meaning never shifts with the brand theme, but the
  // exact tone is mode-specific: a light pink "danger soft" fill is
  // illegible on a dark card, and the deep green that reads as "safe" on
  // white disappears against a dark background.
  final Color dangerSoft;
  final Color safe;
  final Color safeStrong;
  final Color dangerStrong;

  final Color bgTop;
  final Color bgMid;
  final Color bgBottom;

  final Color blobPrimary;
  final Color blobSecondary;

  final Color glassSurface;
  final Color glassBorder;
  final Color navSurface;

  /// One elevation step above [glassSurface] — chips, wells and the pill
  /// behind an icon, i.e. anything sitting *on* a card.
  final Color raisedSurface;

  const AppPalette({
    required this.id,
    required this.label,
    required this.isDark,
    required this.primary,
    required this.primaryDeep,
    required this.primarySoft,
    required this.primaryMist,
    required this.primaryMistDeep,
    required this.foreground,
    required this.slate,
    required this.slateLight,
    required this.dangerSoft,
    required this.safe,
    required this.safeStrong,
    required this.dangerStrong,
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.blobPrimary,
    required this.blobSecondary,
    required this.glassSurface,
    required this.glassBorder,
    required this.navSurface,
    required this.raisedSurface,
  });

  LinearGradient get backgroundGradient => LinearGradient(
        colors: [bgTop, bgMid, bgBottom],
        stops: const [0.0, 0.45, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  LinearGradient get primaryGradient => LinearGradient(
        colors: [primary, primaryDeep],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  /// Tinted fill behind a status icon. Composited against the card rather
  /// than left translucent in dark mode, so it stays a flat tile instead of
  /// glowing through whatever sits behind it.
  Color iconWash(Color accent) => isDark
      ? Color.alphaBlend(accent.withValues(alpha: 0.15), glassSurface)
      : accent.withValues(alpha: 0.12);

  /// Neutral chip/well fill used inside cards (e.g. the pill behind an
  /// alert icon) — white in light mode, the next elevation step in dark.
  Color get wellSurface => raisedSurface;

  /// Drop-shadow color for lifted surfaces. Must be derived from black
  /// rather than from [foreground]: in dark mode the foreground is
  /// near-white, so tinting a shadow with it paints a halo around every
  /// card instead of a shadow beneath it.
  Color shadow({double lightAlpha = 0.08}) => isDark
      ? Colors.black.withValues(alpha: 0.45)
      : const Color(0xFF1E1B4B).withValues(alpha: lightAlpha);

  /// Light mode builds depth out of translucency and blur over an ambient
  /// background. Dark mode can't: a white veil over a dark ground gives
  /// every card the same milky tone and flattens the hierarchy, which is
  /// what makes an inverted light theme look cheap. Dark instead uses
  /// opaque, discrete elevation steps, so blur and the ambient wash are
  /// switched off rather than dimmed.
  bool get usesBlur => !isDark;

  bool get usesAmbientGlow => !isDark;

  /// Shadow stack for a filled primary button. A colored glow under a
  /// button reads as decoration; on a dark ground it reads as neon. Dark
  /// gets a plain occlusion shadow instead.
  List<BoxShadow> buttonShadow(Color accent) => isDark
      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))]
      : [BoxShadow(color: accent.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))];
}

/// The hue-specific colors that stay constant between a theme's light and
/// dark variants — everything else (background, text, glass tint) is
/// derived per brightness mode in [AppPalettes].
class _Hue {
  final String id;
  final String label;
  final Color primary;
  final Color primaryDeep;
  final Color accentSecondary; // the ambient "second blob" accent
  const _Hue({
    required this.id,
    required this.label,
    required this.primary,
    required this.primaryDeep,
    required this.accentSecondary,
  });
}

class AppPalettes {
  static const _violetHue = _Hue(
    id: 'violet',
    label: 'Violet Bloom',
    primary: AppColors.violet,
    primaryDeep: Color(0xFF6D28D9),
    accentSecondary: Color(0xFF4FD1C5),
  );

  static const _haitiHue = _Hue(
    id: 'haiti',
    label: 'Haiti',
    primary: Color(0xFF58536E),
    primaryDeep: Color(0xFF423E56),
    accentSecondary: Color(0xFF4FD1C5),
  );

  static const _skyHue = _Hue(
    id: 'sky',
    label: 'Clear Sky',
    primary: Color(0xFF0369A1),
    primaryDeep: Color(0xFF075985),
    accentSecondary: Color(0xFF16A34A),
  );

  static const _rubyHue = _Hue(
    id: 'ruby',
    label: 'Ruby Bloom',
    primary: Color(0xFFE11D48),
    primaryDeep: Color(0xFFBE123C),
    accentSecondary: Color(0xFFF59E0B),
  );

  static const List<_Hue> _hues = [_violetHue, _haitiHue, _skyHue, _rubyHue];

  /// Semantic status colors, per brightness mode. Light mode keeps the
  /// original tokens; dark mode lightens them so they clear WCAG AA body
  /// contrast (4.5:1) against the dark surfaces below instead of muddying
  /// into them.
  static const _safeLight = AppColors.safe;
  static const _safeStrongLight = Color(0xFF00734F);
  static const _dangerStrongLight = Color(0xFF800000);

  // Deliberately a step off the stock neon mint/salmon: still unmistakably
  // green and red, but desaturated enough to sit in a restrained interface.
  static const _safeDark = Color(0xFF3FB985);
  static const _safeStrongDark = Color(0xFF62CCA0);
  static const _dangerStrongDark = Color(0xFFE79A9A);

  /// Light-mode background gradient + text tones per hue — kept distinct
  /// (rather than one shared light shell) so each theme still reads as its
  /// own identity, the way the original 3 light themes did.
  static final Map<String, _Surface> _lightSurfaces = {
    'violet': _Surface(
      bgTop: const Color(0xFFF7F5FF),
      bgMid: const Color(0xFFEDEAFF),
      bgBottom: const Color(0xFFDDD7FF),
      foreground: AppColors.midnight,
      // One step darker than the AppColors defaults the admin side still
      // uses: those tones only reach ~3.2:1 against a glass card, which
      // fails AA for the caption sizes they're used at. Verified in
      // test/theme_contrast_test.dart.
      slate: const Color(0xFF5A5685),
      slateLight: const Color(0xFF6E6A9A),
      primary: _violetHue.primary,
      primaryDeep: _violetHue.primaryDeep,
      primarySoft: AppColors.violetSoft,
      primaryMist: AppColors.violetMist,
      primaryMistDeep: AppColors.violetMistDeep,
      dangerSoft: AppColors.dangerSoft,
    ),
    'haiti': _Surface(
      bgTop: const Color(0xFFF8F7FA),
      bgMid: const Color(0xFFF0EEF4),
      bgBottom: const Color(0xFFE3E0EA),
      foreground: const Color(0xFF2E2B3B),
      slate: const Color(0xFF524E66),
      slateLight: const Color(0xFF67637D),
      primary: _haitiHue.primary,
      primaryDeep: _haitiHue.primaryDeep,
      primarySoft: const Color(0xFFF1F0F5),
      primaryMist: const Color(0xFFE7E5EE),
      primaryMistDeep: const Color(0xFFD6D3E1),
      dangerSoft: AppColors.dangerSoft,
    ),
    'sky': _Surface(
      bgTop: const Color(0xFFF5FAFF),
      bgMid: const Color(0xFFE9F3FD),
      bgBottom: const Color(0xFFD7EBFB),
      foreground: const Color(0xFF0C4A6E),
      slate: const Color(0xFF3F6076),
      slateLight: const Color(0xFF4C7189),
      primary: _skyHue.primary,
      primaryDeep: _skyHue.primaryDeep,
      primarySoft: const Color(0xFFE7F3FF),
      primaryMist: const Color(0xFFD6EAFB),
      primaryMistDeep: const Color(0xFFBFE0F7),
      dangerSoft: AppColors.dangerSoft,
    ),
    'ruby': _Surface(
      bgTop: const Color(0xFFFFFFFF),
      bgMid: const Color(0xFFFFF3F4),
      bgBottom: const Color(0xFFFFE1E3),
      foreground: const Color(0xFF4C0519),
      slate: const Color(0xFF6B4650),
      slateLight: const Color(0xFF855C68),
      primary: _rubyHue.primary,
      primaryDeep: _rubyHue.primaryDeep,
      primarySoft: const Color(0xFFFFF1F2),
      primaryMist: const Color(0xFFFFE4E6),
      primaryMistDeep: const Color(0xFFFECDD3),
      dangerSoft: AppColors.dangerSoft,
    ),
  };

  /// Dark-mode surfaces. Built on a near-neutral base carrying only a
  /// whisper of the hue, with the theme's identity expressed through the
  /// accent instead of a saturated background — a visibly colored gradient
  /// is what makes a dark theme read as a template rather than a tool.
  /// Backgrounds are nearly flat (the three stops sit within a few points
  /// of each other), and card/raised surfaces are opaque steps above them
  /// so elevation is legible without translucency.
  static final Map<String, _Surface> _darkSurfaces = {
    'violet': _Surface(
      bgTop: const Color(0xFF121116),
      bgMid: const Color(0xFF100F14),
      bgBottom: const Color(0xFF0D0C10),
      foreground: const Color(0xFFE7E6EC),
      slate: const Color(0xFFA9A6B6),
      slateLight: const Color(0xFF8B8899),
      primary: const Color(0xFF9B8AF0),
      primaryDeep: const Color(0xFF7C6BDA),
      primarySoft: const Color(0xFF221F2E),
      primaryMist: const Color(0xFF2C2939),
      primaryMistDeep: const Color(0xFF3D3950),
      dangerSoft: const Color(0xFF2B1719),
      cardSurface: const Color(0xFF1A181F),
      cardRaised: const Color(0xFF232029),
      cardBorder: const Color(0xFF2C2A34),
    ),
    'haiti': _Surface(
      bgTop: const Color(0xFF121317),
      bgMid: const Color(0xFF101115),
      bgBottom: const Color(0xFF0D0E11),
      foreground: const Color(0xFFE6E7EB),
      slate: const Color(0xFFA7A9B4),
      slateLight: const Color(0xFF8A8C97),
      primary: const Color(0xFFA8ABBD),
      primaryDeep: const Color(0xFF868A9C),
      primarySoft: const Color(0xFF1F2127),
      primaryMist: const Color(0xFF292B33),
      primaryMistDeep: const Color(0xFF3A3D47),
      dangerSoft: const Color(0xFF2B1719),
      cardSurface: const Color(0xFF191A1F),
      cardRaised: const Color(0xFF222429),
      cardBorder: const Color(0xFF2B2D34),
    ),
    'sky': _Surface(
      bgTop: const Color(0xFF0F1418),
      bgMid: const Color(0xFF0D1216),
      bgBottom: const Color(0xFF0A0E12),
      foreground: const Color(0xFFE3E8EC),
      slate: const Color(0xFF9FAAB4),
      slateLight: const Color(0xFF828D97),
      primary: const Color(0xFF5AACDB),
      primaryDeep: const Color(0xFF3C8CBA),
      primarySoft: const Color(0xFF16222B),
      primaryMist: const Color(0xFF1D2E39),
      primaryMistDeep: const Color(0xFF2A4351),
      dangerSoft: const Color(0xFF2B1719),
      cardSurface: const Color(0xFF161C21),
      cardRaised: const Color(0xFF1F262C),
      cardBorder: const Color(0xFF283037),
    ),
    'ruby': _Surface(
      bgTop: const Color(0xFF161113),
      bgMid: const Color(0xFF130F11),
      bgBottom: const Color(0xFF100C0E),
      foreground: const Color(0xFFEBE5E7),
      slate: const Color(0xFFB4A6AA),
      slateLight: const Color(0xFF968A8E),
      primary: const Color(0xFFDD7385),
      primaryDeep: const Color(0xFFBC5568),
      primarySoft: const Color(0xFF2A1D20),
      primaryMist: const Color(0xFF36262A),
      primaryMistDeep: const Color(0xFF4C353A),
      dangerSoft: const Color(0xFF2B1719),
      cardSurface: const Color(0xFF1E1719),
      cardRaised: const Color(0xFF271F21),
      cardBorder: const Color(0xFF302729),
    ),
  };

  static AppPalette _build(_Hue hue, {required bool isDark}) {
    final s = (isDark ? _darkSurfaces : _lightSurfaces)[hue.id]!;
    return AppPalette(
      id: hue.id,
      label: hue.label,
      isDark: isDark,
      primary: s.primary,
      primaryDeep: s.primaryDeep,
      primarySoft: s.primarySoft,
      primaryMist: s.primaryMist,
      primaryMistDeep: s.primaryMistDeep,
      foreground: s.foreground,
      slate: s.slate,
      slateLight: s.slateLight,
      dangerSoft: s.dangerSoft,
      safe: isDark ? _safeDark : _safeLight,
      safeStrong: isDark ? _safeStrongDark : _safeStrongLight,
      dangerStrong: isDark ? _dangerStrongDark : _dangerStrongLight,
      bgTop: s.bgTop,
      bgMid: s.bgMid,
      bgBottom: s.bgBottom,
      // Dark mode draws no ambient wash at all — see usesAmbientGlow.
      blobPrimary: isDark ? Colors.transparent : s.primary.withValues(alpha: 0.16),
      blobSecondary: isDark ? Colors.transparent : hue.accentSecondary.withValues(alpha: 0.10),
      // Opaque steps in dark, translucent glass in light.
      glassSurface: isDark ? s.cardSurface! : Colors.white.withValues(alpha: 0.62),
      glassBorder: isDark ? s.cardBorder! : Colors.white.withValues(alpha: 0.7),
      // The nav bar sits over arbitrary scrolling content, so in light mode
      // it needs more opacity than a plain card to keep its icons readable.
      navSurface: isDark ? s.cardSurface! : Colors.white.withValues(alpha: 0.8),
      raisedSurface: isDark ? s.cardRaised! : Colors.white.withValues(alpha: 0.7),
    );
  }

  static final Map<String, AppPalette> _lightById = {
    for (final h in _hues) h.id: _build(h, isDark: false)
  };
  static final Map<String, AppPalette> _darkById = {
    for (final h in _hues) h.id: _build(h, isDark: true)
  };

  /// The app's default identity — Violet Bloom, light.
  static AppPalette get violet => _lightById['violet']!;

  /// The default hue id, used wherever a stored preference is missing or
  /// unreadable.
  static const String defaultHueId = 'violet';

  /// All 4 hues rendered for the given brightness, for the theme swatch
  /// picker — so a swatch previews the theme as it will actually look in
  /// the mode the user is currently in.
  static List<AppPalette> allFor({required bool isDark}) =>
      _hues.map((h) => resolve(h.id, isDark: isDark)).toList();

  /// Resolves a stored hue id + brightness to a concrete palette. Falls
  /// back to the default theme for an unknown/legacy id (e.g. the old
  /// 'ocean'/'midnight' ids, or no value at all) so no migration is needed.
  static AppPalette resolve(String hueId, {bool isDark = false}) {
    final map = isDark ? _darkById : _lightById;
    return map[hueId] ?? map[defaultHueId]!;
  }
}

/// One brightness mode's worth of surface + text tones for a single hue.
/// Both the light and dark maps above are described in these same terms so
/// the two modes stay structurally identical and can't drift apart.
class _Surface {
  final Color bgTop, bgMid, bgBottom;
  final Color foreground, slate, slateLight;
  final Color primary, primaryDeep, primarySoft, primaryMist, primaryMistDeep;
  final Color dangerSoft;

  /// Opaque elevation steps. Dark mode only — light mode composes its
  /// surfaces from translucent white over the ambient background instead.
  final Color? cardSurface, cardRaised, cardBorder;

  const _Surface({
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.foreground,
    required this.slate,
    required this.slateLight,
    required this.primary,
    required this.primaryDeep,
    required this.primarySoft,
    required this.primaryMist,
    required this.primaryMistDeep,
    required this.dangerSoft,
    this.cardSurface,
    this.cardRaised,
    this.cardBorder,
  });
}
