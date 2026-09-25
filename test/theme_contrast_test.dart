import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/theme/mediwrist_theme.dart';
import 'package:mediwrist/theme_controller.dart';

/// Relative luminance per WCAG 2.1, used by [_contrast] below.
double _luminance(Color c) {
  double channel(double s) => s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// WCAG 2.1 contrast ratio between two opaque colors (1.0 – 21.0).
double _contrast(Color fg, Color bg) {
  final a = _luminance(fg);
  final b = _luminance(bg);
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

/// Chroma as the spread between the brightest and dimmest channel. HSL
/// saturation is the wrong measure near white and black, where a 1/255
/// step reads as "33% saturated".
double _spread(Color c) => [c.r, c.g, c.b].reduce(math.max) - [c.r, c.g, c.b].reduce(math.min);

double _hue(Color c) => HSLColor.fromColor(c).hue;

double _hueApart(Color a, Color b) {
  final d = (_hue(a) - _hue(b)).abs();
  return math.min(d, 360 - d);
}

void main() {
  final palettes = [...AppPalettes.allFor(isDark: false), ...AppPalettes.allFor(isDark: true)];

  group('WCAG AA contrast', () {
    // Caregivers of every age read this app, often at a glance and under
    // stress: every tone has to clear AA against each surface it is
    // actually painted on, in both appearances, in every colourway.
    for (final p in palettes) {
      final mode = p.isDark ? 'dark' : 'light';
      final surfaces = [('body', p.body), ('window', p.window), ('face', p.face)];

      test('${p.id} ($mode): text tones clear 4.5:1 on the body, a window and a key', () {
        for (final (name, bg) in surfaces) {
          expect(_contrast(p.ink, bg), greaterThanOrEqualTo(4.5), reason: 'ink on $name');
          expect(_contrast(p.inkSoft, bg), greaterThanOrEqualTo(4.5), reason: 'inkSoft on $name');
          expect(_contrast(p.inkFaint, bg), greaterThanOrEqualTo(4.5), reason: 'inkFaint (captions) on $name');
        }
        // The page title sits on the body at a glance.
        expect(_contrast(p.ink, p.body), greaterThanOrEqualTo(7.0), reason: 'page title on the body');
      });

      test('${p.id} ($mode): the colourway reads as text, as a key and when latched', () {
        // Links, text keys and focused field labels are the accent, on the
        // body, in a window, or on a light key (the Trend key's glyph).
        for (final (name, bg) in surfaces) {
          expect(_contrast(p.accent, bg), greaterThanOrEqualTo(4.5), reason: 'accent on $name');
        }
        // The primary key carries its legend, and stands out from the body
        // as the thing to press.
        expect(_contrast(p.onKey, p.key), greaterThanOrEqualTo(4.5), reason: 'legend on the primary key');
        expect(_contrast(p.key, p.body), greaterThanOrEqualTo(3.0), reason: 'primary key against the body');
        // The latched tab, segment and theme, and the Acknowledge key.
        expect(_contrast(p.onAccentWash, p.accentWash), greaterThanOrEqualTo(4.5), reason: 'latched legend');
        // The brand plaque's mark.
        expect(_contrast(p.onKey, p.key), greaterThanOrEqualTo(3.0), reason: 'mark on the brand plaque');
      });

      test('${p.id} ($mode): control outlines clear 3:1 (WCAG 1.4.11)', () {
        for (final (name, bg) in surfaces) {
          expect(_contrast(p.edge, bg), greaterThanOrEqualTo(3.0), reason: 'edge on $name');
        }
      });

      test('${p.id} ($mode): every status panel reads in full', () {
        // Caution tints the panel amber and a fall tints it red; the
        // supporting line under the headline is inkSoft on that tint.
        for (final (name, tint) in [('warn wash', p.warnWash), ('danger wash', p.dangerWash)]) {
          expect(_contrast(p.ink, tint), greaterThanOrEqualTo(4.5), reason: 'ink on $name');
          expect(_contrast(p.inkSoft, tint), greaterThanOrEqualTo(4.5), reason: 'inkSoft on $name');
        }
        // The ring is a graphic that carries meaning with its shape and
        // colour, so it clears 3:1 on the panel it is lit in.
        for (final (state, panel) in [
          (RingState.clear, p.window),
          (RingState.waiting, p.window),
          (RingState.check, p.warnWash),
          (RingState.fall, p.dangerWash),
        ]) {
          expect(
            _contrast(MwStatusRing.colorFor(p, state), panel),
            greaterThanOrEqualTo(3.0),
            reason: '${state.name} ring on its panel',
          );
        }
        // Headlines take the status ink on their own tint.
        expect(_contrast(p.warnInk, p.warnWash), greaterThanOrEqualTo(4.5), reason: 'caution headline');
        expect(_contrast(p.dangerInk, p.dangerWash), greaterThanOrEqualTo(4.5), reason: 'fall headline');
      });

      test('${p.id} ($mode): status words and indicators read in a window', () {
        for (final (name, ink) in [('safe', p.safeInk), ('warn', p.warnInk), ('danger', p.dangerInk)]) {
          expect(_contrast(ink, p.window), greaterThanOrEqualTo(4.5), reason: '$name words in a window');
        }
        // Indicators are graphics; amber is exempt on purpose, since it is
        // always ringed in warnInk and paired with warnInk words.
        expect(_contrast(p.safe, p.window), greaterThanOrEqualTo(3.0), reason: 'safe indicator');
        expect(_contrast(p.danger, p.window), greaterThanOrEqualTo(3.0), reason: 'danger indicator');
        expect(_contrast(p.warnInk, p.window), greaterThanOrEqualTo(3.0), reason: 'amber indicator ring');
      });

      test('${p.id} ($mode): the emergency keys carry their legends', () {
        expect(_contrast(Colors.white, p.dangerKey), greaterThanOrEqualTo(4.5), reason: 'white on the Call key');
        expect(_contrast(p.dangerKey, p.dangerWash), greaterThanOrEqualTo(3.0), reason: 'Call key on the fall panel');
        expect(_contrast(p.safeInk, p.safeWash), greaterThanOrEqualTo(4.5), reason: 'Mark as safe legend');
        expect(_contrast(p.dangerInk, p.body), greaterThanOrEqualTo(4.5), reason: 'Delete account legend');
      });

      test('${p.id} ($mode): every glyph well reads', () {
        // Severity and empty-state glyphs, each on the well it's pressed into.
        for (final (name, glyph, fill) in [
          ('neutral', p.inkSoft, p.body),
          ('safe', p.safeInk, p.safeWash),
          ('warn', p.warnInk, p.warnWash),
          ('danger', p.dangerInk, p.dangerWash),
          ('fall', p.danger, p.dangerWash),
        ]) {
          expect(_contrast(glyph, fill), greaterThanOrEqualTo(3.0), reason: '$name well');
        }
      });
    }
  });

  group('the moulding', () {
    test('windows are recessed and keys raised, in every colourway and mode', () {
      // The one rule the design rests on: what you read is set into the
      // body, what you press stands off it. By tone as well as by shading.
      for (final p in palettes) {
        final mode = '${p.id} ${p.isDark ? 'dark' : 'light'}';
        expect(_luminance(p.window), lessThan(_luminance(p.body)), reason: '$mode: window must sit below the body');
        expect(_luminance(p.face), greaterThan(_luminance(p.body)), reason: '$mode: a key must stand off the body');
        expect(_contrast(p.window, p.body), greaterThanOrEqualTo(1.08), reason: '$mode: window a visible step down');
        expect(_luminance(p.lip), lessThan(_luminance(p.face)), reason: '$mode: a key\'s lip is its shadow side');
        expect(_luminance(p.shade), lessThan(_luminance(p.window)), reason: '$mode: a recess is shaded at its top');
      }
    });

    test('a picked colourway tints the body and nothing that is read', () {
      for (final isDark in [false, true]) {
        final all = AppPalettes.allFor(isDark: isDark);
        final first = all.first;
        final mode = isDark ? 'dark' : 'light';
        for (final p in all) {
          // Windows, keys and text are one neutral ramp, so a reading always
          // sits on the same ground whatever the theme.
          for (final (name, tone, base) in [
            ('window', p.window, first.window),
            ('face', p.face, first.face),
            ('groove', p.groove, first.groove),
            ('hairline', p.hairline, first.hairline),
            ('edge', p.edge, first.edge),
            ('ink', p.ink, first.ink),
            ('inkSoft', p.inkSoft, first.inkSoft),
            ('inkFaint', p.inkFaint, first.inkFaint),
          ]) {
            expect(tone, base, reason: '${p.id} $mode $name differs from the other colourways');
          }
          for (final (name, tone) in [('window', p.window), ('face', p.face)]) {
            expect(_spread(tone), lessThan(0.025), reason: '${p.id} $mode $name is tinted');
          }
          if (p.id == AppPalettes.defaultHueId) {
            // The default unit is untinted porcelain by day and charcoal by
            // night: no hue for a reading or an accent to fight.
            expect(_spread(p.body), lessThan(0.025), reason: '${p.id} $mode body picked up a tint');
          } else {
            // A picked colourway visibly carries its own hue into the body
            // (the owner asked for the theme colour to be present on the
            // background), and not a neighbour's.
            expect(_spread(p.body), greaterThanOrEqualTo(8 / 255), reason: '${p.id} $mode body lost its tint');
            expect(_hueApart(p.body, p.accent), lessThan(30), reason: '${p.id} $mode body is not in its own hue');
          }
        }
      }
    });

    test('status colours never change with the colourway', () {
      // An alert must mean the same thing whatever theme is picked.
      for (final isDark in [false, true]) {
        final all = AppPalettes.allFor(isDark: isDark);
        final first = all.first;
        for (final p in all) {
          expect(p.safe, first.safe);
          expect(p.warn, first.warn);
          expect(p.danger, first.danger);
          expect(p.dangerKey, first.dangerKey);
          expect(p.safeWash, first.safeWash);
          expect(p.warnWash, first.warnWash);
          expect(p.dangerWash, first.dangerWash);
        }
      }
    });
  });

  group('palette resolution', () {
    test('defaults to the graphite colourway in light mode', () {
      final controller = ThemeController();
      expect(controller.palette.id, 'graphite');
      expect(controller.palette.label, 'Graphite');
      expect(controller.palette.isDark, isFalse);
    });

    test('offers four colourways, the default first', () {
      expect(AppPalettes.allFor(isDark: false).map((p) => p.id), ['graphite', 'indigo', 'teal', 'rose']);
    });

    test('a colour saved by an older build keeps its colourway', () {
      // The four current ids are the ones older builds already stored.
      for (final id in ['indigo', 'teal', 'rose', 'graphite']) {
        expect(AppPalettes.resolve(id).id, id);
        expect(AppPalettes.resolve(id, isDark: true).id, id);
      }
    });

    test('retired and unknown ids land on the default', () {
      for (final id in ['sky', 'blue', 'violet', 'ruby', 'haiti', 'ocean', 'midnight', 'light', 'dark', '']) {
        expect(AppPalettes.resolve(id).id, 'graphite', reason: id);
        expect(AppPalettes.resolve(id, isDark: true).id, 'graphite', reason: id);
      }
    });

    test('the default accent never lands on a status hue', () {
      // What you can press must never be read as a status.
      for (final isDark in [false, true]) {
        final p = AppPalettes.resolve(AppPalettes.defaultHueId, isDark: isDark);
        for (final (name, status) in [('safe', p.safe), ('warn', p.warn), ('danger', p.danger)]) {
          expect(
            _hueApart(p.accent, status),
            greaterThan(60),
            reason: 'the default accent sits too close to $name (${isDark ? 'dark' : 'light'})',
          );
        }
      }
    });

    test('brightness and colourway are independent axes', () {
      final controller = ThemeController();
      controller.setTheme('teal');
      controller.setBrightnessMode(AppBrightnessMode.dark);
      expect(controller.palette.id, 'teal', reason: 'colourway survives a mode switch');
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
      controller.applyStored(themeId: 'rose', brightnessId: 'dark');
      expect(controller.themeId, 'rose');
      expect(controller.brightnessMode, AppBrightnessMode.dark);
      expect(controller.palette.isDark, isTrue);
    });
  });
}
