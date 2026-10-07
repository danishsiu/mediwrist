// Development-only: renders caregiver screens to PNG for visual review.
// Run: flutter test test/_render --dart-define=RENDER=<group>
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'screens.dart';

const _group = String.fromEnvironment('RENDER', defaultValue: 'all');
final _scale = double.parse(const String.fromEnvironment('TEXT_SCALE', defaultValue: '1.0'));
final _width = double.parse(const String.fromEnvironment('WIDTH', defaultValue: '360'));
final _height = double.parse(const String.fromEnvironment('HEIGHT', defaultValue: '800'));
final _insets = double.parse(const String.fromEnvironment('INSETS', defaultValue: '0'));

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
  await family('Roboto', ['$sdk/roboto-medium.ttf', '$sdk/roboto-regular.ttf']);
}

void main() {
  setUpAll(_loadFonts);

  for (final entry in renderScreens().entries) {
    if (_group != 'all' && !entry.key.startsWith(_group)) continue;
    for (final dark in [false, true]) {
      testWidgets('render ${entry.key} ${dark ? 'dark' : 'light'}', (tester) async {
        final key = GlobalKey();
        tester.view.physicalSize = Size(_width * 2, _height * 2);
        tester.view.devicePixelRatio = 2;
        tester.view.padding = FakeViewPadding(top: _insets * 2, bottom: _insets * 2);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(RepaintBoundary(key: key, child: entry.value(dark, _scale)));
        await tester.pump(const Duration(milliseconds: 100));
        // Let the logo's asset decode for real before the frame is taken.
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
        await tester.pump(const Duration(seconds: 3));
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final name = '${entry.key}-${dark ? 'dark' : 'light'}${_scale == 1.0 ? '' : '-x$_scale'}${_width == 360 ? '' : '-w${_width.toInt()}'}${_height == 800 ? '' : '-h${_height.toInt()}'}${_insets == 0 ? '' : '-i${_insets.toInt()}'}';
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('.impeccable/review/render').createSync(recursive: true);
          File('.impeccable/review/render/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
        });
      });
    }
  }
}
