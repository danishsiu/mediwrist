import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// The color a translucent glass card actually resolves to once composited
/// over the ambient background — this, not the raw gradient, is what most
/// body text is read against.
Color _cardSurface(AppPalette p) => Color.alphaBlend(p.glassSurface, p.bgMid);

void main() {
  final palettes = [
    ...AppPalettes.allFor(isDark: false),
    ...AppPalettes.allFor(isDark: true),
  ];

  group('WCAG AA contrast', () {
    // Healthcare app aimed partly at elderly users: text tones have to
    // clear AA against the surface they're actually painted on, in both
    // appearances, for every selectable hue.
    for (final p in palettes) {
      final mode = p.isDark ? 'dark' : 'light';

      test('${p.id} ($mode): body text on card surface clears 4.5:1', () {
        final card = _cardSurface(p);
        expect(_contrast(p.foreground, card), greaterThanOrEqualTo(4.5),
            reason: 'foreground on card');
        expect(_contrast(p.slate, card), greaterThanOrEqualTo(4.5),
            reason: 'slate on card');
        expect(_contrast(p.slateLight, card), greaterThanOrEqualTo(4.5),
            reason: 'slateLight (captions) on card');
      });

      test('${p.id} ($mode): text on the raw gradient clears 4.5:1', () {
        // Section labels and page headings sit directly on the gradient,
        // whose darkest stop in light mode is the worst case.
        for (final bg in [p.bgTop, p.bgMid, p.bgBottom]) {
          expect(_contrast(p.foreground, bg), greaterThanOrEqualTo(4.5));
          expect(_contrast(p.slate, bg), greaterThanOrEqualTo(4.5));
        }
      });

      test('${p.id} ($mode): brand primary is legible as text', () {
        // primary is used for links, active nav labels and button text.
        expect(_contrast(p.primary, _cardSurface(p)), greaterThanOrEqualTo(4.5));
      });

      test('${p.id} ($mode): status colors stay distinguishable', () {
        final card = _cardSurface(p);
        // 3:1 is the AA floor for large text and graphical objects, which
        // is what these are used as (big status headings, icons, dots).
        expect(_contrast(p.safeStrong, card), greaterThanOrEqualTo(3.0),
            reason: 'safeStrong ("All Clear") on card');
        expect(_contrast(p.dangerStrong, p.dangerSoft), greaterThanOrEqualTo(3.0),
            reason: 'dangerStrong on the danger card fill');
      });
    }
  });

  group('palette resolution', () {
    test('defaults to the violet theme in light mode', () {
      final controller = ThemeController();
      expect(controller.palette.id, 'violet');
      expect(controller.palette.isDark, isFalse);
    });

    test('legacy and unknown hue ids fall back to violet', () {
      for (final legacy in ['ocean', 'midnight', 'light', 'dark', '']) {
        expect(AppPalettes.resolve(legacy).id, 'violet');
        expect(AppPalettes.resolve(legacy, isDark: true).id, 'violet');
      }
    });

    test('brightness and hue are independent axes', () {
      final controller = ThemeController();
      controller.setTheme('sky');
      controller.setBrightnessMode(AppBrightnessMode.dark);
      expect(controller.palette.id, 'sky', reason: 'hue survives a mode switch');
      expect(controller.palette.isDark, isTrue);

      controller.setBrightnessMode(AppBrightnessMode.light);
      expect(controller.palette.id, 'sky');
      expect(controller.palette.isDark, isFalse);
    });

    test('system mode follows the device, explicit modes override it', () {
      final controller = ThemeController();
      controller.setPlatformBrightness(Brightness.dark);
      expect(controller.isDark, isTrue, reason: 'system follows the device');

      controller.setBrightnessMode(AppBrightnessMode.light);
      expect(controller.isDark, isFalse,
          reason: 'an explicit choice must win over the device setting');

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
      controller.applyStored(themeId: 'ruby', brightnessId: 'dark');
      expect(controller.themeId, 'ruby');
      expect(controller.brightnessMode, AppBrightnessMode.dark);
      expect(controller.palette.isDark, isTrue);
    });
  });
}
