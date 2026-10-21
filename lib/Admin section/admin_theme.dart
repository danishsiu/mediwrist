import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'call_light/care_theme.dart';
import 'call_light/theme_palette.dart';

/// The admin console follows the caregiver side's Teal (2026-10-21, the
/// owner's request): only its green/cyan hue, nothing else. Surfaces are the
/// Teal body and neutral ink ramp, and the lamps come straight from the
/// caregiver palettes so a status color means the same on both sides.
/// Checked in test/admin_contrast_test.dart.
abstract final class AdminPalettes {
  /// By day the Teal accent is the brand tile, primary actions, section
  /// headers and the ink on the pale band.
  static final AppPalette light = _build(
    isDark: false,
    canvas: const Color(0xFFEEF3F4),
    plate: const Color(0xFFFAFCFC),
    sunk: const Color(0xFFDDE7E9),
    hairline: const Color(0xFFCBD7DA),
    edge: const Color(0xFF677A7E),
    lensMilk: const Color(0xFFD3E0E3),
    ink: const Color(0xFF1A1C1D),
    inkSoft: const Color(0xFF45484A),
    inkFaint: const Color(0xFF585B5D),
    zone: const Color(0xFF2B616D),
    zoneDeep: const Color(0xFF1D4750),
    onZone: const Color(0xFFFFFFFF),
    lens: const Color(0xFFD3E6EA),
    onLens: const Color(0xFF1D4750),
    band: const Color(0xFFC8DEE3),
    onBand: const Color(0xFF1D4750),
  );

  /// By night the accent is lifted to the pale Teal and the band deepens.
  static final AppPalette dark = _build(
    isDark: true,
    canvas: const Color(0xFF0F1C1F),
    plate: const Color(0xFF16262A),
    sunk: const Color(0xFF1F3338),
    hairline: const Color(0xFF2A3F44),
    edge: const Color(0xFF6F8D94),
    lensMilk: const Color(0xFF2C444A),
    ink: const Color(0xFFEAEBEB),
    inkSoft: const Color(0xFFB7B9BA),
    inkFaint: const Color(0xFF989B9C),
    zone: const Color(0xFF8FC7D2),
    zoneDeep: const Color(0xFF6FB0BD),
    onZone: const Color(0xFF12292E),
    lens: const Color(0xFF1A3940),
    onLens: const Color(0xFFD3ECF0),
    band: const Color(0xFF1A3940),
    onBand: const Color(0xFFD3ECF0),
  );

  static AppPalette of({required bool isDark}) => isDark ? dark : light;

  static AppPalette _build({
    required bool isDark,
    required Color canvas,
    required Color plate,
    required Color sunk,
    required Color hairline,
    required Color edge,
    required Color lensMilk,
    required Color ink,
    required Color inkSoft,
    required Color inkFaint,
    required Color zone,
    required Color zoneDeep,
    required Color onZone,
    required Color lens,
    required Color onLens,
    required Color band,
    required Color onBand,
  }) {
    final lamps = AppPalettes.resolve(AppPalettes.defaultHueId, isDark: isDark);
    return AppPalette(
      id: 'admin',
      label: 'Admin teal',
      isDark: isDark,
      canvas: canvas,
      plate: plate,
      sunk: sunk,
      hairline: hairline,
      edge: edge,
      lensMilk: lensMilk,
      ink: ink,
      inkSoft: inkSoft,
      inkFaint: inkFaint,
      zone: zone,
      zoneDeep: zoneDeep,
      onZone: onZone,
      lens: lens,
      onLens: onLens,
      band: band,
      onBand: onBand,
      safe: lamps.safe,
      safeInk: lamps.safeInk,
      safeWash: lamps.safeWash,
      warn: lamps.warn,
      warnInk: lamps.warnInk,
      warnWash: lamps.warnWash,
      danger: lamps.danger,
      dangerInk: lamps.dangerInk,
      dangerWash: lamps.dangerWash,
      dangerFill: lamps.dangerFill,
    );
  }
}

/// Hands the admin palette to every admin screen, the way [AppThemeScope]
/// does for the caregiver side.
class AdminPaletteScope extends InheritedWidget {
  final AppPalette palette;

  const AdminPaletteScope({super.key, required this.palette, required super.child});

  static AppPalette of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AdminPaletteScope>();
    assert(scope != null, 'AdminPaletteScope not found in context');
    return scope!.palette;
  }

  @override
  bool updateShouldNotify(AdminPaletteScope oldWidget) => palette != oldWidget.palette;
}

/// The admin's light/dark choice, kept on this device. It can't live with
/// the caregiver settings under `patients/{uid}`: writing there would make
/// an admin-only account show up in the console's own patient lists.
abstract final class AdminAppearanceStore {
  static const _key = 'admin.brightnessMode';

  /// Whether dark was the last choice. Anything else (nothing saved yet,
  /// "system" from an earlier build, unreadable storage) opens light.
  static Future<bool> loadDark() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_key) == 'dark';
    } catch (e) {
      debugPrint('MediWrist: admin appearance not loaded: $e');
      return false;
    }
  }

  static Future<void> save({required bool isDark}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, isDark ? 'dark' : 'light');
    } catch (e) {
      // The choice still applies for this session.
      debugPrint('MediWrist: admin appearance not saved: $e');
    }
  }
}

/// Switching between light and dark. The console is photographed as it
/// looks, repainted in the other appearance underneath, and the photo is
/// cut away in a circle growing from the button that was pressed, so the
/// new look spreads out from the switch like a light coming on. With
/// animations removed it switches at once.
class AdminAppearanceReveal extends StatefulWidget {
  final Widget child;

  const AdminAppearanceReveal({super.key, required this.child});

  static const Duration duration = Duration(milliseconds: 480);

  /// The photo of the old look while it's being cut away.
  static const overlayKey = ValueKey('admin-appearance-reveal');

  @override
  State<AdminAppearanceReveal> createState() => AdminAppearanceRevealState();
}

class AdminAppearanceRevealState extends State<AdminAppearanceReveal> with SingleTickerProviderStateMixin {
  final _console = GlobalKey();

  /// Made up front, not on first use: a console that never switched would
  /// otherwise create it in dispose(), where a ticker can't be made.
  late final AnimationController _spread;

  ui.Image? _before;
  Offset _origin = Offset.zero;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _spread = AnimationController(vsync: this, duration: AdminAppearanceReveal.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _clear();
      });
  }

  /// Runs [change], which repaints the console in the other appearance,
  /// and spreads it out from [origin] (global). A press that lands while the
  /// old look is still being photographed is dropped, so two quick presses
  /// can't both read the same starting appearance.
  Future<void> run({required Offset origin, required VoidCallback change}) async {
    if (_capturing) return;
    if (Care.reduceMotion(context)) {
      change();
      return;
    }
    _capturing = true;
    try {
      // A switch in the middle of a reveal starts from the look on screen.
      _spread.stop();
      _clear();
      final before = await _photograph();
      if (!mounted) {
        before?.dispose();
        return;
      }
      if (before != null) {
        final box = context.findRenderObject()! as RenderBox;
        setState(() {
          _before = before;
          _origin = box.globalToLocal(origin);
        });
      }
      change();
      if (before != null) _spread.forward(from: 0);
    } finally {
      _capturing = false;
    }
  }

  /// The console as the last finished frame drew it, or null to switch
  /// without a reveal.
  Future<ui.Image?> _photograph() async {
    final boundary = _console.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    // Only a painted frame can be photographed, and the button's ripple
    // may have marked the console for repaint a moment ago.
    for (var frame = 0; frame < 3; frame++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !boundary.attached) return null;
      var dirty = false;
      assert(() {
        dirty = boundary.debugNeedsPaint;
        return true;
      }());
      if (dirty) continue;
      try {
        return boundary.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
      } catch (e) {
        debugPrint('MediWrist: appearance reveal skipped: $e');
        return null;
      }
    }
    return null;
  }

  void _clear() {
    final before = _before;
    if (before == null) return;
    setState(() => _before = null);
    // Dropped after the frame that stops drawing it.
    WidgetsBinding.instance.addPostFrameCallback((_) => before.dispose());
  }

  @override
  void dispose() {
    _spread.dispose();
    _before?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final before = _before;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(key: _console, child: widget.child),
        if (before != null)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: CustomPaint(
                  key: AdminAppearanceReveal.overlayKey,
                  painter: _RevealPainter(image: before, origin: _origin, spread: _spread),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Draws the old look everywhere outside a circle around [origin] that
/// grows until it reaches the farthest corner.
class _RevealPainter extends CustomPainter {
  final ui.Image image;
  final Offset origin;
  final Animation<double> spread;

  _RevealPainter({required this.image, required this.origin, required this.spread}) : super(repaint: spread);

  @override
  void paint(Canvas canvas, Size size) {
    final reach = [
      size.topLeft(Offset.zero),
      size.topRight(Offset.zero),
      size.bottomLeft(Offset.zero),
      size.bottomRight(Offset.zero),
    ].map((corner) => (corner - origin).distance).reduce(math.max);
    final radius = reach * Curves.easeOutCubic.transform(spread.value);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: origin, radius: radius));
    canvas
      ..save()
      ..clipPath(outside)
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.none,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_RevealPainter old) => old.image != image || old.origin != origin || old.spread != spread;
}
