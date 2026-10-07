// Development-only: renders the caregiver screens the promo video uses,
// at 3x, into video/public/promo/screens/. Run:
//   flutter test test/_render/promo_render_test.dart
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/caregiver/fall_countdown_dialog.dart';
import 'package:mediwrist/theme/mediwrist_theme.dart';
import 'package:mediwrist/vitals_service.dart';
import 'screens.dart';

const _out = 'video/public/promo/screens';
const _width = 360.0;
const _height = 800.0;
const _ratio = 3.0;

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> paths) async {
    final loader = FontLoader(name);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  final sdk = '${Platform.environment['FLUTTER_ROOT'] ?? 'C:/Development/flutter'}/bin/cache/artifacts/material_fonts';
  await family('Rubik', [for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/Rubik-$w.ttf']);
  await family('PublicSans', [for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/PublicSans-$w.ttf']);
  await family('MaterialIcons', ['$sdk/materialicons-regular.otf']);
}

/// The countdown as the app shows it: the dialog over the Vitals fall
/// screen, behind the barrier.
Widget _countdown(AppPalette p) => app(
  p,
  1.0,
  Stack(
    children: [
      Positioned.fill(
        child: shell(
          p,
          1.0,
          monitor(p, CurrentVitals(heartRate: 112, spo2: 96, deviceStatus: 'Danger', motionStatus: 'Fall Detected')),
          alertLit: true,
        ),
      ),
      Positioned.fill(child: ModalBarrier(color: Colors.black.withValues(alpha: 0.54))),
      Material(
        type: MaterialType.transparency,
        child: FallCountdownDialog(
          palette: p,
          seconds: 15,
          // Never completes, so the "Calling" state holds for the render.
          onExpire: () => Completer<void>().future,
          onCancel: () async {},
          onCallNow: () async {},
        ),
      ),
    ],
  ),
);

void main() {
  setUpAll(_loadFonts);

  final screens = renderScreens();
  // (file name, widget, seconds to let the countdown run)
  final jobs = <(String, Widget Function(), int)>[
    for (final id in ['teal', 'graphite', 'indigo', 'rose'])
      for (final dark in [false, true])
        (
          'vitals-$id-${dark ? 'dark' : 'light'}',
          () => shell(
            palette(dark, id),
            1.0,
            monitor(palette(dark, id), CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: now)),
          ),
          0,
        ),
    ('trends-teal-light', () => screens['trends-heart']!(false, 1.0), 0),
    ('alerts-teal-light', () => screens['alerts-list']!(false, 1.0), 0),
    ('device-teal-light', () => screens['device-healthy']!(false, 1.0), 0),
    ('vitals-fall-teal-light', () => screens['vitals-fall']!(false, 1.0), 0),
    for (final left in [15, 10, 5]) ('countdown-$left', () => _countdown(palette(false)), 15 - left),
    ('countdown-calling', () => _countdown(palette(false)), 16),
  ];

  for (final (name, build, seconds) in jobs) {
    testWidgets('promo $name', (tester) async {
      final key = GlobalKey();
      tester.view.physicalSize = const Size(_width * _ratio, _height * _ratio);
      tester.view.devicePixelRatio = _ratio;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(RepaintBoundary(key: key, child: build()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      for (var i = 0; i < seconds; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pump(const Duration(milliseconds: 500));
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: _ratio);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory(_out).createSync(recursive: true);
        File('$_out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
      // Tear down so the countdown's timer stops with it.
      await tester.pumpWidget(const SizedBox());
    });
  }
}
