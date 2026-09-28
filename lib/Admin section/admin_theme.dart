import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'call_light/care_theme.dart';
import 'call_light/theme_palette.dart';

/// The admin console's own color, #004F94, in both appearances. It never
/// follows the ward color a caregiver picks: staff should always know
/// they're in the console.
///
/// Surfaces and text reuse the Clinic blue ramp (the same hue family), and
/// the lamps come straight from the caregiver palettes so a status color
/// means the same on both sides. Checked in test/theme_contrast_test.dart.
abstract final class AdminPalettes {
  /// By day #004F94 is the brand tile, primary actions, section headers
  /// and the ink on the pale band.
  static final AppPalette light = _build(
    isDark: false,
    canvas: const Color(0xFFF5F7FA),
    plate: const Color(0xFFFCFDFF),
    sunk: const Color(0xFFE7ECF3),
    hairline: const Color(0xFFD5DCE5),
    edge: const Color(0xFF748192),
    lensMilk: const Color(0xFFDEE5EF),
    ink: const Color(0xFF141F2D),
    inkSoft: const Color(0xFF414E5F),
    inkFaint: const Color(0xFF576372),
    zone: const Color(0xFF004F94),
    zoneDeep: const Color(0xFF003C79),
    onZone: const Color(0xFFFFFFFF),
    lens: const Color(0xFFD6E8FE),
    onLens: const Color(0xFF04386A),
    band: const Color(0xFFD4E5F8),
    onBand: const Color(0xFF004F94),
  );

  /// By night #004F94 itself would read at about 2:1 on the wall, so the
  /// same hue is lifted to a pale tint, and the band deepens to navy.
  static final AppPalette dark = _build(
    isDark: true,
    canvas: const Color(0xFF0E1116),
    plate: const Color(0xFF161B20),
    sunk: const Color(0xFF20252C),
    hairline: const Color(0xFF2C323A),
    edge: const Color(0xFF6A7684),
    lensMilk: const Color(0xFF333A43),
    ink: const Color(0xFFE6EAEF),
    inkSoft: const Color(0xFFB3BBC6),
    inkFaint: const Color(0xFF969FAB),
    zone: const Color(0xFF92C2FA),
    zoneDeep: const Color(0xFF74A8E5),
    onZone: const Color(0xFF012244),
    lens: const Color(0xFF1E3959),
    onLens: const Color(0xFFD4E9FF),
    band: const Color(0xFF0D2F52),
    onBand: const Color(0xFFD4E9FF),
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
      label: 'Admin blue',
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
