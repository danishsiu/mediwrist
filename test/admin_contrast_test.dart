import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/Admin%20section/admin_theme.dart';
import 'package:mediwrist/Admin%20section/call_light/theme_palette.dart';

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
  // The admin console keeps the Call Light palette (lib/Admin section/call_light)
  // in its own fixed blue; the caregiver side's colourways are in theme_contrast_test.
  final palettes = [AdminPalettes.light, AdminPalettes.dark];

  group('WCAG AA contrast', () {
    // Staff read the console at a glance: every text tone has to clear AA
    // against each surface it is actually painted on, in both appearances.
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


    test('admin lamp colors match the Call Light lamps', () {
      // An alert must mean the same thing wherever it is shown.
      for (final isDark in [false, true]) {
        final ref = AppPalettes.allFor(isDark: isDark).first;
        final p = AdminPalettes.of(isDark: isDark);
        expect(p.safe, ref.safe);
        expect(p.warn, ref.warn);
        expect(p.danger, ref.danger);
        expect(p.dangerFill, ref.dangerFill);
      }
    });
  });
}
