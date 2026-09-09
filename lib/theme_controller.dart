import 'package:flutter/material.dart';
import 'theme_palette.dart';

/// How the app decides between the light and dark appearance. Stored as
/// the string values below so the preference round-trips through Firebase
/// unchanged.
enum AppBrightnessMode {
  system('system', 'System', Icons.brightness_auto_rounded),
  light('light', 'Light', Icons.light_mode_rounded),
  dark('dark', 'Dark', Icons.dark_mode_rounded);

  final String id;
  final String label;
  final IconData icon;
  const AppBrightnessMode(this.id, this.label, this.icon);

  /// Unknown/legacy values fall back to following the device, so a stored
  /// preference written by an older build never leaves the app stuck.
  static AppBrightnessMode fromId(String? id) =>
      AppBrightnessMode.values.firstWhere(
        (m) => m.id == id,
        orElse: () => AppBrightnessMode.system,
      );
}

/// Holds the patient-facing app's currently selected color theme (hue) and
/// brightness mode, and notifies listeners when either changes, so a
/// Profile screen selection can repaint the rest of the app (nav bar,
/// background, cards) live.
///
/// Hue and brightness are deliberately independent: picking "Clear Sky"
/// shouldn't force the user back into light mode, and switching to dark
/// shouldn't lose their chosen hue.
class ThemeController extends ChangeNotifier {
  String _themeId = AppPalettes.defaultHueId;
  AppBrightnessMode _brightnessMode = AppBrightnessMode.system;
  bool _platformIsDark = false;

  String get themeId => _themeId;
  AppBrightnessMode get brightnessMode => _brightnessMode;

  /// Whether the app is currently painting dark, after resolving
  /// [AppBrightnessMode.system] against the device setting.
  bool get isDark => switch (_brightnessMode) {
        AppBrightnessMode.light => false,
        AppBrightnessMode.dark => true,
        AppBrightnessMode.system => _platformIsDark,
      };

  AppPalette get palette => AppPalettes.resolve(_themeId, isDark: isDark);

  void setTheme(String id) {
    if (id == _themeId) return;
    _themeId = id;
    notifyListeners();
  }

  void setBrightnessMode(AppBrightnessMode mode) {
    if (mode == _brightnessMode) return;
    _brightnessMode = mode;
    notifyListeners();
  }

  /// Applies both stored preferences at once — used when loading the saved
  /// settings at startup, so the app repaints a single time instead of
  /// flashing through an intermediate theme.
  void applyStored({required String themeId, required String? brightnessId}) {
    final mode = AppBrightnessMode.fromId(brightnessId);
    if (themeId == _themeId && mode == _brightnessMode) return;
    _themeId = themeId;
    _brightnessMode = mode;
    notifyListeners();
  }

  /// Tracks the device's own light/dark setting. Only matters while the
  /// mode is [AppBrightnessMode.system] — in the other two modes the user
  /// has overridden the device, so a platform change must not repaint.
  void setPlatformBrightness(Brightness brightness) {
    final isDarkPlatform = brightness == Brightness.dark;
    if (isDarkPlatform == _platformIsDark) return;
    _platformIsDark = isDarkPlatform;
    if (_brightnessMode == AppBrightnessMode.system) notifyListeners();
  }
}

/// Makes the current [ThemeController] reachable from any descendant via
/// [AppThemeScope.of] — used by screens (e.g. ProfileScreen) that are built
/// below HomeScreen but aren't HomeScreen's own instance methods.
class AppThemeScope extends InheritedNotifier<ThemeController> {
  const AppThemeScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppThemeScope>();
    assert(scope != null, 'AppThemeScope not found in context');
    return scope!.notifier!;
  }
}
