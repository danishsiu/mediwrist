import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/Admin%20section/admin_theme.dart';
import 'package:mediwrist/theme_controller.dart';
import 'package:mediwrist/theme_palette.dart';

/// Relative luminance per WCAG 2.1, used by [_contrast] below.
double _luminance(Color c) {
  double channel(double v) {
    final s = v; // already 0..1
    return s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// WCAG 2.1 contrast ratio between two opaque colors (1.0 – 21.0).
double _contrast(Color fg, Color bg) {
  final a = _luminance(fg);
  final b = _luminance(bg);
  final lighter = math.max(a, b);
  final darker = math.min(a, b);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  // The admin console's fixed blue is held to the same bar as the ward colors.
  final palettes = [
    ...AppPalettes.allFor(isDark: false),
    ...AppPalettes.allFor(isDark: true),
    AdminPalettes.light,
    AdminPalettes.dark,
  ];

  group('WCAG AA contrast', () {
    // Caregivers of every age read this app, often at a glance and under
    // stress: every text tone has to clear AA against each surface it is
    // actually painted on, in both appearances, for every ward color.
    for (final p in palettes) {
      final mode = p.isDark ? 'dark' : 'light';

      test('${p.id} ($mode): text tones clear 4.5:1 on wall, plate and well', () {
        for (final (name, bg) in [('canvas', p.canvas), ('plate', p.plate), ('sunk', p.sunk)]) {
          expect(_contrast(p.ink, bg), greaterThanOrEqualTo(4.5), reason: 'ink on $name');
          expect(_contrast(p.inkSoft, bg), greaterThanOrEqualTo(4.5), reason: 'inkSoft on $name');
          expect(_contrast(p.inkFaint, bg), greaterThanOrEqualTo(4.5), reason: 'inkFaint (captions) on $name');
        }
      });

      test('${p.id} ($mode): the ward color is legible as text and as a fill', () {
        // zone is used for links, text buttons and focused labels…
        expect(_contrast(p.zone, p.plate), greaterThanOrEqualTo(4.5), reason: 'zone on plate');
        expect(_contrast(p.zone, p.canvas), greaterThanOrEqualTo(4.5), reason: 'zone on canvas');
        // …and as the fill of primary buttons and the brand tab.
        expect(_contrast(p.onZone, p.zone), greaterThanOrEqualTo(4.5), reason: 'onZone on zone');
        // The navigation indicator and selected choices.
        expect(_contrast(p.onLens, p.lens), greaterThanOrEqualTo(4.5), reason: 'onLens on lens');
      });

      test('${p.id} ($mode): the ward band carries readable titles and icons', () {
        // Page titles, the log-out icon and the status bar sit on the band.
        expect(_contrast(p.onBand, p.band), greaterThanOrEqualTo(4.5), reason: 'onBand on band');
        // A quiet tone step, but a visible one: the band has to read as the
        // ward's region against the wall and the plates that overlap it.
        expect(_contrast(p.band, p.canvas), greaterThanOrEqualTo(1.15), reason: 'band against wall');
        expect(_contrast(p.band, p.plate), greaterThanOrEqualTo(1.15), reason: 'band against plate');
        // Section headers are set in the ward color straight on the wall.
        expect(_contrast(p.zone, p.canvas), greaterThanOrEqualTo(4.5), reason: 'zone headers on canvas');
      });

      test('${p.id} ($mode): control outlines clear 3:1 (WCAG 1.4.11)', () {
        expect(_contrast(p.edge, p.plate), greaterThanOrEqualTo(3.0), reason: 'edge on plate');
        expect(_contrast(p.edge, p.sunk), greaterThanOrEqualTo(3.0), reason: 'edge on sunk');
      });

      test('${p.id} ($mode): status text reads on its own wash and on a plate', () {
        for (final (name, ink, wash) in [
          ('safe', p.safeInk, p.safeWash),
          ('warn', p.warnInk, p.warnWash),
          ('danger', p.dangerInk, p.dangerWash),
        ]) {
          expect(_contrast(ink, wash), greaterThanOrEqualTo(4.5), reason: '$name ink on its wash');
          expect(_contrast(ink, p.plate), greaterThanOrEqualTo(4.5), reason: '$name ink on plate');
        }
        // Body copy inside the fall card sits on the danger wash.
        expect(_contrast(p.ink, p.dangerWash), greaterThanOrEqualTo(4.5), reason: 'ink on danger wash');
        expect(_contrast(p.inkSoft, p.dangerWash), greaterThanOrEqualTo(4.5), reason: 'inkSoft on danger wash');
      });

      test('${p.id} ($mode): lamps read as graphics and the call button carries white text', () {
        // 3:1 is the AA floor for graphical objects. The amber lamp is
        // exempt on purpose: it is always ringed in warnInk and paired
        // with warnInk text, never shown alone.
        expect(_contrast(p.safe, p.plate), greaterThanOrEqualTo(3.0), reason: 'safe lamp on plate');
        expect(_contrast(p.danger, p.plate), greaterThanOrEqualTo(3.0), reason: 'danger lamp on plate');
        expect(_contrast(p.danger, p.dangerWash), greaterThanOrEqualTo(3.0), reason: 'danger lamp on its wash');
        expect(_contrast(Colors.white, p.dangerFill), greaterThanOrEqualTo(4.5), reason: 'white on call button');
      });
    }

    test('lamp colors never change with the ward color', () {
      // An alert must mean the same thing whatever theme is picked.
      for (final isDark in [false, true]) {
        final all = [...AppPalettes.allFor(isDark: isDark), AdminPalettes.of(isDark: isDark)];
        final first = all.first;
        for (final p in all) {
          expect(p.safe, first.safe);
          expect(p.warn, first.warn);
          expect(p.danger, first.danger);
          expect(p.dangerFill, first.dangerFill);
        }
      }
    });
  });

  group('palette resolution', () {
    test('defaults to the purple theme in light mode', () {
      final controller = ThemeController();
      expect(controller.palette.id, 'violet');
      expect(controller.palette.label, 'Purple');
      expect(controller.palette.isDark, isFalse);
    });

    test('offers four ward colors, purple first', () {
      expect(AppPalettes.allFor(isDark: false).map((p) => p.id), ['violet', 'blue', 'teal', 'graphite']);
    });

    test('retired theme ids land on their nearest successor', () {
      expect(AppPalettes.resolve('sky').id, 'blue');
      expect(AppPalettes.resolve('haiti').id, 'graphite');
      expect(AppPalettes.resolve('ruby').id, 'violet');
      expect(AppPalettes.resolve('sky', isDark: true).id, 'blue');
    });

    test('unknown hue ids fall back to purple', () {
      for (final legacy in ['ocean', 'midnight', 'light', 'dark', '']) {
        expect(AppPalettes.resolve(legacy).id, 'violet');
        expect(AppPalettes.resolve(legacy, isDark: true).id, 'violet');
      }
    });

    test('brightness and hue are independent axes', () {
      final controller = ThemeController();
      controller.setTheme('teal');
      controller.setBrightnessMode(AppBrightnessMode.dark);
      expect(controller.palette.id, 'teal', reason: 'hue survives a mode switch');
      expect(controller.palette.isDark, isTrue);

      controller.setBrightnessMode(AppBrightnessMode.light);
      expect(controller.palette.id, 'teal');
      expect(controller.palette.isDark, isFalse);
    });

    test('system mode follows the device, explicit modes override it', () {
      final controller = ThemeController();
      controller.setPlatformBrightness(Brightness.dark);
      expect(controller.isDark, isTrue, reason: 'system follows the device');

      controller.setBrightnessMode(AppBrightnessMode.light);
      expect(controller.isDark, isFalse, reason: 'an explicit choice must win over the device setting');

      controller.setBrightnessMode(AppBrightnessMode.system);
      expect(controller.isDark, isTrue);
    });

    test('unknown stored brightness ids fall back to system', () {
      expect(AppBrightnessMode.fromId(null), AppBrightnessMode.system);
      expect(AppBrightnessMode.fromId('sepia'), AppBrightnessMode.system);
      expect(AppBrightnessMode.fromId('dark'), AppBrightnessMode.dark);
    });

    test('applyStored restores both axes at once', () {
      final controller = ThemeController();
      controller.applyStored(themeId: 'graphite', brightnessId: 'dark');
      expect(controller.themeId, 'graphite');
      expect(controller.brightnessMode, AppBrightnessMode.dark);
      expect(controller.palette.isDark, isTrue);
    });
  });
}
