// Admin console only. The caregiver side moved to the Base Station system in
// lib/theme/ (2026-09-24); these Call Light files were kept here, unchanged, so
// the admin redesign built on them keeps working. Don't import them from caregiver code.

import 'package:flutter/material.dart';

/// One fully-resolved color identity for the app — a ward color (hue) in
/// one brightness. Only the admin console paints from it now
/// (`AdminPalettes` builds its fixed blue on it).
///
/// The palette is the "call light" system, three rules deep:
/// - One hue-tinted neutral ramp paints every surface and text tone
///   (canvas → plate → sunk → hairline, ink → inkSoft → inkFaint), so
///   depth comes from tone steps, not glass or glow.
/// - The ward color ([zone], [band]) only orients: the ward band across
///   the top of every tab, the navigation lens, section headers, primary
///   actions. It never signals status.
/// - Lamps carry status, one cause per color: green in range, amber out
///   of range, red a fall. They are identical across ward colors, so an
///   alert can never change meaning with the theme.
///
/// Every value below was derived from one OKLCH ramp per hue and checked
/// in test/theme_contrast_test.dart; retune there, not by eye.
class AppPalette {
  final String id;
  final String label;
  final bool isDark;

  /// The wall every screen sits on.
  final Color canvas;

  /// Enamel plates: cards, bars, dialogs.
  final Color plate;

  /// Wells and tracks recessed into a plate: range tracks, off switches.
  final Color sunk;

  /// Plate edges and dividers. Decorative — never the only boundary of a
  /// control; that's [edge].
  final Color hairline;

  /// Outline of anything you can type into or toggle. Clears 3:1 against
  /// plate and sunk (WCAG 1.4.11), which [hairline] deliberately doesn't.
  final Color edge;

  /// The milky acrylic of a lamp lens that isn't lit.
  final Color lensMilk;

  final Color ink;
  final Color inkSoft;
  final Color inkFaint;

  final Color zone;
  final Color zoneDeep;
  final Color onZone;

  /// Tonal container in the ward color — the navigation indicator and
  /// selected choices.
  final Color lens;
  final Color onLens;

  /// The ward band: the signage stripe across the top of every caregiver
  /// tab (status bar, top bar and a strip behind the first plate). It is
  /// the ward color at region scale — orientation, never status — and it
  /// is always a quiet tone step, never a block of full-strength color: a
  /// pale ward tone with deep ward ink by day, a deep ward tone with pale
  /// ink by night.
  final Color band;
  final Color onBand;

  final Color safe;
  final Color safeInk;
  final Color safeWash;

  final Color warn;
  final Color warnInk;
  final Color warnWash;

  final Color danger;
  final Color dangerInk;
  final Color dangerWash;

  /// Fill for the emergency call button — dark enough to carry white text.
  final Color dangerFill;

  const AppPalette({
    required this.id,
    required this.label,
    required this.isDark,
    required this.canvas,
    required this.plate,
    required this.sunk,
    required this.hairline,
    required this.edge,
    required this.lensMilk,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.zone,
    required this.zoneDeep,
    required this.onZone,
    required this.lens,
    required this.onLens,
    required this.band,
    required this.onBand,
    required this.safe,
    required this.safeInk,
    required this.safeWash,
    required this.warn,
    required this.warnInk,
    required this.warnWash,
    required this.danger,
    required this.dangerInk,
    required this.dangerWash,
    required this.dangerFill,
  });

  Brightness get brightness => isDark ? Brightness.dark : Brightness.light;

  /// Light mode lifts a plate with a short contact shadow plus a soft
  /// ambient one, tinted from the ink so it reads as shade, not smudge.
  /// Dark mode separates plates by tone alone: a shadow on a near-black
  /// wall is invisible at best and a grey halo at worst.
  List<BoxShadow> get plateShadow => isDark
      ? const []
      : [
          BoxShadow(color: ink.withValues(alpha: 0.05), blurRadius: 2, offset: const Offset(0, 1)),
          BoxShadow(color: ink.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6)),
        ];
}

/// The hue-specific half of a palette: surfaces, text and the ward color.
/// Lamp colors live in [_Lamps] because they must not vary by hue.
class _Ward {
  final Color canvas, plate, sunk, hairline, edge, lensMilk;
  final Color ink, inkSoft, inkFaint;
  final Color zone, zoneDeep, onZone, lens, onLens;
  final Color band, onBand;

  const _Ward({
    required this.canvas,
    required this.plate,
    required this.sunk,
    required this.hairline,
    required this.edge,
    required this.lensMilk,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.zone,
    required this.zoneDeep,
    required this.onZone,
    required this.lens,
    required this.onLens,
    required this.band,
    required this.onBand,
  });
}

class _Lamps {
  final Color safe, safeInk, safeWash;
  final Color warn, warnInk, warnWash;
  final Color danger, dangerInk, dangerWash, dangerFill;

  const _Lamps({
    required this.safe,
    required this.safeInk,
    required this.safeWash,
    required this.warn,
    required this.warnInk,
    required this.warnWash,
    required this.danger,
    required this.dangerInk,
    required this.dangerWash,
    required this.dangerFill,
  });
}

class AppPalettes {
  /// The default hue id, used wherever a stored preference is missing or
  /// unreadable.
  static const String defaultHueId = 'violet';

  /// Picker order. Purple leads because it's the brand; the rest are
  /// alternatives a caregiver can choose, never status colors.
  static const List<String> _order = ['violet', 'blue', 'teal', 'graphite'];

  static const Map<String, String> _labels = {
    'violet': 'Purple',
    'blue': 'Clinic blue',
    'teal': 'Scrubs teal',
    'graphite': 'Graphite',
  };

  /// Ids written by older builds, mapped to the closest current ward so a
  /// saved choice survives the palette change: Clear Sky was a blue, Haiti
  /// a grey-violet. Ruby Bloom has no successor — a red brand color sat
  /// too close to the danger lamp — so it lands on the default.
  static const Map<String, String> _legacy = {'sky': 'blue', 'haiti': 'graphite', 'ruby': 'violet'};

  /// Day is the night corridor's twin, not its inverse: a near-neutral
  /// wall with only a whisper of the hue, white plates, and the ward band
  /// as a pale tone step with deep ward ink. The full ward color is kept
  /// for the brand tile, primary actions and section headers.
  static const Map<String, _Ward> _light = {
    'violet': _Ward(
      canvas: Color(0xFFF7F6FA),
      plate: Color(0xFFFEFDFF),
      sunk: Color(0xFFEDEAF2),
      hairline: Color(0xFFDDD9E4),
      edge: Color(0xFF837C90),
      lensMilk: Color(0xFFE6E2EE),
      ink: Color(0xFF201B2B),
      inkSoft: Color(0xFF50495C),
      inkFaint: Color(0xFF645E70),
      zone: Color(0xFF6941A1),
      zoneDeep: Color(0xFF512E80),
      onZone: Color(0xFFFFFFFF),
      lens: Color(0xFFEAE1FE),
      onLens: Color(0xFF3F2365),
      band: Color(0xFFE6DEF5),
      onBand: Color(0xFF3F2365),
    ),
    'blue': _Ward(
      canvas: Color(0xFFF5F7FA),
      plate: Color(0xFFFCFDFF),
      sunk: Color(0xFFE7ECF3),
      hairline: Color(0xFFD5DCE5),
      edge: Color(0xFF748192),
      lensMilk: Color(0xFFDEE5EF),
      ink: Color(0xFF141F2D),
      inkSoft: Color(0xFF414E5F),
      inkFaint: Color(0xFF576372),
      zone: Color(0xFF155AA7),
      zoneDeep: Color(0xFF064485),
      onZone: Color(0xFFFFFFFF),
      lens: Color(0xFFD6E8FF),
      onLens: Color(0xFF033469),
      band: Color(0xFFDAE6F7),
      onBand: Color(0xFF033469),
    ),
    'teal': _Ward(
      canvas: Color(0xFFF4F8F8),
      plate: Color(0xFFFCFEFE),
      sunk: Color(0xFFE5EEEE),
      hairline: Color(0xFFD2DEDF),
      edge: Color(0xFF6E8587),
      lensMilk: Color(0xFFDAE8E8),
      ink: Color(0xFF0B2223),
      inkSoft: Color(0xFF3A5253),
      inkFaint: Color(0xFF516667),
      zone: Color(0xFF00696E),
      zoneDeep: Color(0xFF005155),
      onZone: Color(0xFFFFFFFF),
      lens: Color(0xFFD6EBEC),
      onLens: Color(0xFF003F42),
      band: Color(0xFFD4E9EA),
      onBand: Color(0xFF003F42),
    ),
    'graphite': _Ward(
      canvas: Color(0xFFF5F6F8),
      plate: Color(0xFFFDFDFE),
      sunk: Color(0xFFEAECF0),
      hairline: Color(0xFFD9DBE0),
      edge: Color(0xFF7C808A),
      lensMilk: Color(0xFFE2E5EA),
      ink: Color(0xFF1A1E26),
      inkSoft: Color(0xFF494D56),
      inkFaint: Color(0xFF5E626A),
      zone: Color(0xFF535B6B),
      zoneDeep: Color(0xFF3F4553),
      onZone: Color(0xFFFFFFFF),
      lens: Color(0xFFE0E6F3),
      onLens: Color(0xFF303540),
      band: Color(0xFFE0E4EB),
      onBand: Color(0xFF303540),
    ),
  };

  /// Dark is a night corridor, not an inverted day: a near-neutral wall
  /// with only a whisper of the hue, opaque plates one tone step up, and
  /// the ward color lifted to a pale tint so it still reads as the brand.
  static const Map<String, _Ward> _dark = {
    'violet': _Ward(
      canvas: Color(0xFF121015),
      plate: Color(0xFF1B191F),
      sunk: Color(0xFF25232B),
      hairline: Color(0xFF333039),
      edge: Color(0xFF777182),
      lensMilk: Color(0xFF3A3741),
      ink: Color(0xFFEAE8EE),
      inkSoft: Color(0xFFBCB8C5),
      inkFaint: Color(0xFFA09CA9),
      zone: Color(0xFFC2A8F1),
      zoneDeep: Color(0xFFAA8DDE),
      onZone: Color(0xFF2B1845),
      lens: Color(0xFF3D3054),
      onLens: Color(0xFFE9DEFF),
      band: Color(0xFF37284F),
      onBand: Color(0xFFE9DEFF),
    ),
    'blue': _Ward(
      canvas: Color(0xFF0E1116),
      plate: Color(0xFF161B20),
      sunk: Color(0xFF20252C),
      hairline: Color(0xFF2C323A),
      edge: Color(0xFF6A7684),
      lensMilk: Color(0xFF333A43),
      ink: Color(0xFFE6EAEF),
      inkSoft: Color(0xFFB3BBC6),
      inkFaint: Color(0xFF969FAB),
      zone: Color(0xFF8DBAF5),
      zoneDeep: Color(0xFF6DA1E3),
      onZone: Color(0xFF042448),
      lens: Color(0xFF223956),
      onLens: Color(0xFFD2E7FF),
      band: Color(0xFF193252),
      onBand: Color(0xFFD2E7FF),
    ),
    'teal': _Ward(
      canvas: Color(0xFF0D1213),
      plate: Color(0xFF141C1C),
      sunk: Color(0xFF1D2727),
      hairline: Color(0xFF293434),
      edge: Color(0xFF65797A),
      lensMilk: Color(0xFF303C3C),
      ink: Color(0xFFE4EBEB),
      inkSoft: Color(0xFFAFBEBF),
      inkFaint: Color(0xFF92A2A3),
      zone: Color(0xFF8AC3C6),
      zoneDeep: Color(0xFF69ACAF),
      onZone: Color(0xFF002B2D),
      lens: Color(0xFF203E3F),
      onLens: Color(0xFFD2EAEB),
      band: Color(0xFF163839),
      onBand: Color(0xFFD2EAEB),
    ),
    'graphite': _Ward(
      canvas: Color(0xFF101113),
      plate: Color(0xFF191A1D),
      sunk: Color(0xFF232428),
      hairline: Color(0xFF303236),
      edge: Color(0xFF71747C),
      lensMilk: Color(0xFF37393E),
      ink: Color(0xFFE8E9EC),
      inkSoft: Color(0xFFB8BBC0),
      inkFaint: Color(0xFF9B9EA5),
      zone: Color(0xFFB1B7C4),
      zoneDeep: Color(0xFF989FAD),
      onZone: Color(0xFF20242C),
      lens: Color(0xFF333843),
      onLens: Color(0xFFE2E5EA),
      band: Color(0xFF2D323C),
      onBand: Color(0xFFE2E5EA),
    ),
  };

  /// Lamp colors per brightness. Light mode keeps them saturated enough to
  /// read as lit against white; dark mode lifts them so they glow rather
  /// than muddy into the wall. The amber lamp is too pale to stand alone
  /// on white as a graphic, so it always ships with [warnInk] beside it.
  static const _Lamps _lampsLight = _Lamps(
    safe: Color(0xFF2C9E58),
    safeInk: Color(0xFF1B6C3A),
    safeWash: Color(0xFFE4F9E9),
    warn: Color(0xFFF2AB35),
    warnInk: Color(0xFF8D5416),
    warnWash: Color(0xFFFFF3DA),
    danger: Color(0xFFCC2E2C),
    dangerInk: Color(0xFFA32321),
    dangerWash: Color(0xFFFFECEB),
    dangerFill: Color(0xFFC22826),
  );

  static const _Lamps _lampsDark = _Lamps(
    safe: Color(0xFF5EC57F),
    safeInk: Color(0xFF98DEAA),
    safeWash: Color(0xFF132819),
    warn: Color(0xFFF2B54A),
    warnInk: Color(0xFFF1CC7E),
    warnWash: Color(0xFF2F220C),
    danger: Color(0xFFED615C),
    dangerInk: Color(0xFFFDB1AA),
    dangerWash: Color(0xFF3B1917),
    dangerFill: Color(0xFFCA3732),
  );

  static AppPalette _build(String id, {required bool isDark}) {
    final w = (isDark ? _dark : _light)[id]!;
    final l = isDark ? _lampsDark : _lampsLight;
    return AppPalette(
      id: id,
      label: _labels[id]!,
      isDark: isDark,
      canvas: w.canvas,
      plate: w.plate,
      sunk: w.sunk,
      hairline: w.hairline,
      edge: w.edge,
      lensMilk: w.lensMilk,
      ink: w.ink,
      inkSoft: w.inkSoft,
      inkFaint: w.inkFaint,
      zone: w.zone,
      zoneDeep: w.zoneDeep,
      onZone: w.onZone,
      lens: w.lens,
      onLens: w.onLens,
      band: w.band,
      onBand: w.onBand,
      safe: l.safe,
      safeInk: l.safeInk,
      safeWash: l.safeWash,
      warn: l.warn,
      warnInk: l.warnInk,
      warnWash: l.warnWash,
      danger: l.danger,
      dangerInk: l.dangerInk,
      dangerWash: l.dangerWash,
      dangerFill: l.dangerFill,
    );
  }

  static final Map<String, AppPalette> _lightById = {for (final id in _order) id: _build(id, isDark: false)};
  static final Map<String, AppPalette> _darkById = {for (final id in _order) id: _build(id, isDark: true)};

  /// The app's default identity — Purple, light.
  static AppPalette get violet => _lightById[defaultHueId]!;

  /// All four ward colors rendered for the given brightness, for the
  /// theme picker — so a swatch previews the theme as it will actually
  /// look in the mode the caregiver is currently in.
  static List<AppPalette> allFor({required bool isDark}) => _order.map((id) => resolve(id, isDark: isDark)).toList();

  /// Resolves a stored hue id + brightness to a concrete palette. Retired
  /// ids map through [_legacy]; anything unknown (including an empty or
  /// missing value) falls back to the default, so no migration is needed.
  static AppPalette resolve(String hueId, {bool isDark = false}) {
    final map = isDark ? _darkById : _lightById;
    return map[hueId] ?? map[_legacy[hueId]] ?? map[defaultHueId]!;
  }
}
