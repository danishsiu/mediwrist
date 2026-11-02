import 'dart:async';
import 'package:flutter/material.dart';
import 'call_light/care_theme.dart';
import 'admin_kit.dart';
import 'admin_theme.dart';
import 'device_fleet.dart';
import 'system_audit.dart';
import 'system_overview.dart';
import 'users_links.dart';

class AdminDashboard extends StatefulWidget {
  final VoidCallback onLogout;
  final String adminEmail;

  const AdminDashboard({
    super.key,
    required this.onLogout,
    required this.adminEmail,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _currentIndex = 0;

  /// Light until dark is chosen; the top bar button flips it.
  bool _dark = false;

  /// Set on the first press, so a slow read of the saved choice can't undo
  /// it.
  bool _appearanceChosen = false;

  @override
  void initState() {
    super.initState();
    // Normally read long before the launch mark lifts, so the console opens
    // straight in the saved appearance.
    AdminAppearanceStore.loadDark().then((dark) {
      if (mounted && !_appearanceChosen) setState(() => _dark = dark);
    });
  }

  final _reveal = GlobalKey<AdminAppearanceRevealState>();

  /// Flips the appearance, revealed from [origin], the button's center.
  void _toggleAppearance(Offset origin) {
    void flip() {
      if (!mounted) return;
      _appearanceChosen = true;
      setState(() => _dark = !_dark);
      unawaited(AdminAppearanceStore.save(isDark: _dark));
    }

    final reveal = _reveal.currentState;
    if (reveal == null) {
      flip();
    } else {
      unawaited(reveal.run(origin: origin, change: flip));
    }
  }

  Widget _renderView() {
    switch (_currentIndex) {
      case 1: return const DeviceFleetScreen();
      case 2: return const UsersLinksScreen();
      case 3: return const SystemAuditScreen();
      default: return const SystemOverviewScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AdminPalettes.of(isDark: _dark);
    // The console paints in its own Teal whatever ward color the app-wide
    // theme carries, down to Material's dialogs, menus and fields.
    return AdminAppearanceReveal(
      key: _reveal,
      child: AdminPaletteScope(
        palette: palette,
        child: Theme(
          data: buildCareTheme(palette),
          // A context below the Theme, so the log-out dialog is in the
          // console's Teal too.
          child: Builder(
            builder: (context) => AdminShell(
              palette: palette,
              index: _currentIndex,
              onSelected: (index) => setState(() => _currentIndex = index),
              adminEmail: widget.adminEmail,
              onToggleAppearance: _toggleAppearance,
              onLogout: () async {
                if (await confirmAdminLogout(context, widget.adminEmail)) widget.onLogout();
              },
              child: _renderView(),
            ),
          ),
        ),
      ),
    );
  }
}
