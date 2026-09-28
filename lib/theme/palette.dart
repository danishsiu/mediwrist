import 'package:flutter/material.dart';

/// Base Station colour tokens: one fully resolved palette for the caregiver
/// side, a colourway in one brightness. The admin console never reads this;
/// it has its own palette in `lib/Admin section/admin_theme.dart`.
///
/// The app is drawn as the wristband's home unit, a moulded appliance, and
/// every token is named for the part of that object it paints:
/// - the [body] is the moulded face every screen is set in: untinted
///   porcelain or charcoal in the default Graphite, and tinted with the
///   colourway when the caregiver picks Indigo, Teal or Rose;
/// - a [window] is recessed into it, and is where readings are read;
/// - a [face] is a raised key, and a [key] is the colourway's primary key;
/// - [shade] and [glint] are the light falling across that moulding.
///
/// Windows, faces and text are one neutral ramp shared by every colourway,
/// so a reading always sits on the same ground. Status colours carry one
/// cause each (green in range, amber out of range, red a fall) and are the
/// same in every colourway, so an alert never changes meaning with the
/// theme. Every value is checked in test/theme_contrast_test.dart.
class AppPalette {
  final String id;
  final String label;
  final bool isDark;

  /// The moulded face of the unit: the page, the top bar and the nav bar.
  final Color body;

  /// A recessed window: readings, lists, inputs, the latched tab.
  final Color window;

  /// The moulded edge along the top inside a recess, and the dark side of
  /// an engraved line.
  final Color shade;

  /// The catch-light along the lower edge of a recess, and the lit side of
  /// an engraved line.
  final Color glint;

  /// A raised light key, a dialog lid, the Trend keys.
  final Color face;

  /// The moulded underside of a raised light key.
  final Color lip;

  /// Channels cut into a window: the range groove, the ring's track, an
  /// off switch, a loading outline.
  final Color groove;

  /// Rules between rows. Decorative: never the only edge of a control.
  final Color hairline;

  /// The outline of anything that can be typed into or toggled. Clears 3:1
  /// on the body, a window and a face (WCAG 1.4.11).
  final Color edge;

  final Color ink;
  final Color inkSoft;
  final Color inkFaint;

  /// The colourway's primary key: Sign in, Save, Refresh.
  final Color key;
  final Color keyLip;
  final Color onKey;

  /// The colourway as legend text and marks: links, text keys, focus, the
  /// latched tab's glyph, the brand mark on the launch screen.
  final Color accent;

  /// A latched (selected) well: the current tab, segment and theme.
  final Color accentWash;
  final Color onAccentWash;

  final Color safe;
  final Color safeInk;
  final Color safeWash;
  final Color safeLip;

  final Color warn;
  final Color warnInk;
  final Color warnWash;

  final Color danger;
  final Color dangerInk;
  final Color dangerWash;

  /// The red call key's face: dark enough to carry white text.
  final Color dangerKey;
  final Color dangerLip;

  const AppPalette({
    required this.id,
    required this.label,
    required this.isDark,
    required this.body,
    required this.window,
    required this.shade,
    required this.glint,
    required this.face,
    required this.lip,
    required this.groove,
    required this.hairline,
    required this.edge,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.key,
    required this.keyLip,
    required this.onKey,
    required this.accent,
    required this.accentWash,
    required this.onAccentWash,
    required this.safe,
    required this.safeInk,
    required this.safeWash,
    required this.safeLip,
    required this.warn,
    required this.warnInk,
    required this.warnWash,
    required this.danger,
    required this.dangerInk,
    required this.dangerWash,
    required this.dangerKey,
    required this.dangerLip,
  });

  Brightness get brightness => isDark ? Brightness.dark : Brightness.light;
}

/// What an indicator is saying. One cause per colour: nothing ([off]), a
/// reading in its safe range ([safe]), a reading outside it ([warn]), a fall
/// ([danger]).
enum LedState { off, safe, warn, danger }

extension LedColors on AppPalette {
  /// The indicator itself, as a graphic.
  Color ledColor(LedState state) => switch (state) {
    LedState.off => groove,
    LedState.safe => safe,
    LedState.warn => warn,
    LedState.danger => danger,
  };

  /// Words that belong next to an indicator in this state.
  Color ledInk(LedState state) => switch (state) {
    LedState.off => inkSoft,
    LedState.safe => safeInk,
    LedState.warn => warnInk,
    LedState.danger => dangerInk,
  };
}

class _Neutrals {
  final Color window, shade, glint, face, lip, groove, hairline, edge;
  final Color ink, inkSoft, inkFaint;

  const _Neutrals({
    required this.window,
    required this.shade,
    required this.glint,
    required this.face,
    required this.lip,
    required this.groove,
    required this.hairline,
    required this.edge,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
  });
}

/// The colourway: the tinted body, the primary key and the accent.
class _Colourway {
  final Color body, key, keyLip, onKey, accent, accentWash, onAccentWash;

  const _Colourway({
    required this.body,
    required this.key,
    required this.keyLip,
    required this.onKey,
    required this.accent,
    required this.accentWash,
    required this.onAccentWash,
  });
}

class _Status {
  final Color safe, safeInk, safeWash, safeLip;
  final Color warn, warnInk, warnWash;
  final Color danger, dangerInk, dangerWash, dangerKey, dangerLip;

  const _Status({
    required this.safe,
    required this.safeInk,
    required this.safeWash,
    required this.safeLip,
    required this.warn,
    required this.warnInk,
    required this.warnWash,
    required this.danger,
    required this.dangerInk,
    required this.dangerWash,
    required this.dangerKey,
    required this.dangerLip,
  });
}

class AppPalettes {
  /// Used wherever a stored preference is missing or unreadable.
  ///
  /// Graphite leads: its body and keys carry no hue at all, and its steel
  /// accent sits more than 60° from every status colour at low chroma, so
  /// nothing the caregiver can press is mistaken for a status or reads as
  /// a stock Material blue.
  static const String defaultHueId = 'graphite';

  /// Picker order: the default first.
  static const List<String> _order = ['graphite', 'indigo', 'teal', 'rose'];

  static const Map<String, String> _labels = {
    'graphite': 'Graphite',
    'indigo': 'Indigo',
    'teal': 'Teal',
    'rose': 'Rose',
  };

  /// Ids written by older builds. The four current ids are the ones those
  /// builds already stored, so a saved choice keeps its colour; the retired
  /// blues, purples and Haiti land on the default.
  static const Map<String, String> _legacy = {
    'sky': 'graphite',
    'blue': 'graphite',
    'violet': 'graphite',
    'ruby': 'graphite',
    'haiti': 'graphite',
  };

  /// Porcelain by day: windows a step darker than the body (recessed),
  /// faces a step lighter (raised). Truly neutral, so no colourway's body
  /// is fought by the ramp set into it.
  static const _Neutrals _neutralLight = _Neutrals(
    window: Color(0xFFDBDCDB),
    shade: Color(0xFFBDBFBE),
    glint: Color(0xFFF8F8F7),
    face: Color(0xFFFBFBFA),
    lip: Color(0xFFC1C2C0),
    groove: Color(0xFFCDCECD),
    hairline: Color(0xFFC9CAC9),
    edge: Color(0xFF747776),
    ink: Color(0xFF1A1C1D),
    inkSoft: Color(0xFF45484A),
    inkFaint: Color(0xFF585B5D),
  );

  /// Soft-touch charcoal by night: the same moulding, with the windows sunk
  /// darker and the keys lifted lighter.
  static const _Neutrals _neutralDark = _Neutrals(
    window: Color(0xFF080909),
    shade: Color(0xFF000000),
    glint: Color(0xFF292A2A),
    face: Color(0xFF2A2B2B),
    lip: Color(0xFF0B0B0B),
    groove: Color(0xFF2D2E2E),
    hairline: Color(0xFF303131),
    edge: Color(0xFF7A7C7D),
    ink: Color(0xFFEAEBEB),
    inkSoft: Color(0xFFB7B9BA),
    inkFaint: Color(0xFF989B9C),
  );

  static const Map<String, _Colourway> _light = {
    // The default: an untinted porcelain unit with graphite keys, and
    // legends in a low-chroma steel, far from every status hue.
    'graphite': _Colourway(
      body: Color(0xFFEBEBE8),
      key: Color(0xFF2A2D2F),
      keyLip: Color(0xFF101213),
      onKey: Color(0xFFFFFFFF),
      accent: Color(0xFF455468),
      accentWash: Color(0xFFCFD5DC),
      onAccentWash: Color(0xFF26303C),
    ),
    'indigo': _Colourway(
      body: Color(0xFFE9EAF3),
      // The brand indigo supplied on 2026-09-24, as a key colour.
      key: Color(0xFF2F314E),
      keyLip: Color(0xFF17182A),
      onKey: Color(0xFFFFFFFF),
      accent: Color(0xFF3A3D72),
      accentWash: Color(0xFFDDDEF0),
      onAccentWash: Color(0xFF2B2D58),
    ),
    'teal': _Colourway(
      body: Color(0xFFE3EDEF),
      key: Color(0xFF2E5A63),
      keyLip: Color(0xFF163035),
      onKey: Color(0xFFFFFFFF),
      accent: Color(0xFF2B616D),
      accentWash: Color(0xFFD3E6EA),
      onAccentWash: Color(0xFF1D4750),
    ),
    'rose': _Colourway(
      body: Color(0xFFF1E8EC),
      key: Color(0xFF7C3050),
      keyLip: Color(0xFF4A172D),
      onKey: Color(0xFFFFFFFF),
      accent: Color(0xFF873457),
      accentWash: Color(0xFFF1DBE4),
      onAccentWash: Color(0xFF5F213C),
    ),
  };

  /// By night the keys turn pale, with dark legends, so the colourway still
  /// reads as the thing to press against a charcoal body.
  static const Map<String, _Colourway> _dark = {
    // Soft-touch charcoal, porcelain keys, pale steel legends.
    'graphite': _Colourway(
      body: Color(0xFF171818),
      key: Color(0xFFDDDFDF),
      keyLip: Color(0xFF8A8D8E),
      onKey: Color(0xFF151617),
      accent: Color(0xFFAEBDCC),
      accentWash: Color(0xFF2B323A),
      onAccentWash: Color(0xFFD8E0E8),
    ),
    'indigo': _Colourway(
      body: Color(0xFF15162A),
      key: Color(0xFFC9CBEB),
      keyLip: Color(0xFF7A7DA3),
      onKey: Color(0xFF1C1E38),
      accent: Color(0xFFB5B8E6),
      accentWash: Color(0xFF2A2C4B),
      onAccentWash: Color(0xFFE1E2F5),
    ),
    'teal': _Colourway(
      body: Color(0xFF0F1C1F),
      key: Color(0xFFBEDCE2),
      keyLip: Color(0xFF6B9199),
      onKey: Color(0xFF12292E),
      accent: Color(0xFF8FC7D2),
      accentWash: Color(0xFF1A3940),
      onAccentWash: Color(0xFFD3ECF0),
    ),
    'rose': _Colourway(
      body: Color(0xFF1F1418),
      key: Color(0xFFEDC6D6),
      keyLip: Color(0xFF9B627B),
      onKey: Color(0xFF3C1024),
      accent: Color(0xFFEBA3C1),
      accentWash: Color(0xFF4A2234),
      onAccentWash: Color(0xFFF8DCE7),
    ),
  };

  /// By day the status colours are deep enough to read on a window; the
  /// amber itself is too pale for that, so anything amber that must be read
  /// is drawn in [AppPalette.warnInk].
  static const _Status _statusLight = _Status(
    safe: Color(0xFF238551),
    safeInk: Color(0xFF17643A),
    safeWash: Color(0xFFD9EFE1),
    safeLip: Color(0xFF8CC4A2),
    warn: Color(0xFFE3A02F),
    warnInk: Color(0xFF85500F),
    warnWash: Color(0xFFF8ECD3),
    danger: Color(0xFFC42B22),
    dangerInk: Color(0xFFA0221B),
    dangerWash: Color(0xFFF9E1DE),
    dangerKey: Color(0xFFC42B22),
    dangerLip: Color(0xFF7E170F),
  );

  static const _Status _statusDark = _Status(
    safe: Color(0xFF5AC486),
    safeInk: Color(0xFF8FDCAE),
    safeWash: Color(0xFF13291C),
    safeLip: Color(0xFF07130C),
    warn: Color(0xFFEFB24B),
    warnInk: Color(0xFFF0CC83),
    warnWash: Color(0xFF2E220E),
    danger: Color(0xFFEF675D),
    dangerInk: Color(0xFFFBB2AB),
    dangerWash: Color(0xFF3B1917),
    dangerKey: Color(0xFFC73A30),
    dangerLip: Color(0xFF6A1812),
  );

  static AppPalette _build(String id, {required bool isDark}) {
    final n = isDark ? _neutralDark : _neutralLight;
    final c = (isDark ? _dark : _light)[id]!;
    final s = isDark ? _statusDark : _statusLight;
    return AppPalette(
      id: id,
      label: _labels[id]!,
      isDark: isDark,
      body: c.body,
      window: n.window,
      shade: n.shade,
      glint: n.glint,
      face: n.face,
      lip: n.lip,
      groove: n.groove,
      hairline: n.hairline,
      edge: n.edge,
      ink: n.ink,
      inkSoft: n.inkSoft,
      inkFaint: n.inkFaint,
      key: c.key,
      keyLip: c.keyLip,
      onKey: c.onKey,
      accent: c.accent,
      accentWash: c.accentWash,
      onAccentWash: c.onAccentWash,
      safe: s.safe,
      safeInk: s.safeInk,
      safeWash: s.safeWash,
      safeLip: s.safeLip,
      warn: s.warn,
      warnInk: s.warnInk,
      warnWash: s.warnWash,
      danger: s.danger,
      dangerInk: s.dangerInk,
      dangerWash: s.dangerWash,
      dangerKey: s.dangerKey,
      dangerLip: s.dangerLip,
    );
  }

  static final Map<String, AppPalette> _lightById = {for (final id in _order) id: _build(id, isDark: false)};
  static final Map<String, AppPalette> _darkById = {for (final id in _order) id: _build(id, isDark: true)};

  /// The default colourway, light: what the mark and brand tile paint
  /// themselves in when nothing hands them a palette.
  static AppPalette get brand => _lightById[defaultHueId]!;

  /// All four colourways for the given brightness, for the theme picker, so
  /// a swatch previews the theme as it will look in the current mode.
  static List<AppPalette> allFor({required bool isDark}) => _order.map((id) => resolve(id, isDark: isDark)).toList();

  /// Resolves a stored id and brightness to a palette. Retired ids map
  /// through [_legacy]; anything unknown (including an empty value) falls
  /// back to the default, so no migration is needed.
  static AppPalette resolve(String hueId, {bool isDark = false}) {
    final map = isDark ? _darkById : _lightById;
    return map[hueId] ?? map[_legacy[hueId]] ?? map[defaultHueId]!;
  }
}
