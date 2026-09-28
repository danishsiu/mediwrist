import 'package:flutter/material.dart';
import 'call_light/care_theme.dart';
import 'call_light/care_widgets.dart';
import '../mediwrist_logo.dart';
import 'call_light/theme_palette.dart';

/// One admin destination: its full name for the sidebar and the top bar,
/// and a short one for the phone's navigation bar.
class AdminDestination {
  final String label;
  final String shortLabel;
  final IconData icon;
  final IconData selectedIcon;

  const AdminDestination(this.label, this.shortLabel, this.icon, this.selectedIcon);
}

const adminDestinations = [
  AdminDestination('Overview', 'Overview', Icons.space_dashboard_outlined, Icons.space_dashboard),
  AdminDestination('Device Fleet', 'Device', Icons.watch_outlined, Icons.watch),
  AdminDestination('Users & Links', 'Users', Icons.group_outlined, Icons.group),
  AdminDestination('System & Audit', 'System', Icons.fact_check_outlined, Icons.fact_check),
];

/// The admin console's frame, in the same Call Light system as the
/// caregiver app: the ward band on top naming the page, plates on the wall
/// below. Wide screens get a sidebar that also holds the signed-in account;
/// phones get the caregiver side's docked navigation bar.
///
/// Pure like the caregiver views: the page, the account and the callbacks
/// come in, so it lays out in tests without Firebase.
class AdminShell extends StatelessWidget {
  final AppPalette palette;
  final int index;
  final ValueChanged<int> onSelected;
  final String adminEmail;
  final VoidCallback onLogout;

  /// Flips the console between light and dark, given the button's center
  /// (global) for the reveal to spread from; [palette] says which it is
  /// now.
  final ValueChanged<Offset> onToggleAppearance;
  final Widget child;

  /// From here the sidebar fits beside a readable page.
  static const double wideFrom = 840;

  const AdminShell({
    super.key,
    required this.palette,
    required this.index,
    required this.onSelected,
    required this.adminEmail,
    required this.onLogout,
    required this.onToggleAppearance,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final wide = MediaQuery.sizeOf(context).width >= wideFrom;
    final body = WardBackdrop(
      palette: p,
      resetKey: index,
      child: CareTabSwitcher(index: index, child: child),
    );
    _AdminTopBar topBar({required bool phone}) => _AdminTopBar(
      palette: p,
      index: index,
      // The title travels the way the navigation reads: along the bottom
      // bar on a phone, down the sidebar on a wide screen.
      axis: phone ? Axis.horizontal : Axis.vertical,
      showMark: phone,
      onToggleAppearance: onToggleAppearance,
      // The sidebar carries log out on wide screens.
      onLogout: phone ? onLogout : null,
    );

    if (!wide) {
      return Scaffold(
        backgroundColor: p.canvas,
        appBar: topBar(phone: true),
        body: body,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: p.plate,
            border: Border(top: BorderSide(color: p.hairline)),
          ),
          child: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: onSelected,
            animationDuration: Care.reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 400),
            destinations: [
              for (final d in adminDestinations)
                NavigationDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: d.shortLabel),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: p.canvas,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Sidebar(palette: p, index: index, onSelected: onSelected, adminEmail: adminEmail, onLogout: onLogout),
          Expanded(
            child: Scaffold(
              backgroundColor: p.canvas,
              appBar: topBar(phone: false),
              body: body,
            ),
          ),
        ],
      ),
    );
  }
}

/// A page body: the Care page padding, and on wide screens a measure that
/// keeps rows and forms from stretching across a monitor.
class AdminPage extends StatelessWidget {
  final List<Widget> children;

  const AdminPage({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: Care.page,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    );
  }
}

/// Rows inside one plate, divided by inset hairlines.
class PlateRows extends StatelessWidget {
  final AppPalette palette;
  final List<Widget> children;

  const PlateRows({super.key, required this.palette, required this.children});

  @override
  Widget build(BuildContext context) {
    return Plate(
      palette: palette,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: 16, endIndent: 16, height: 1, color: palette.hairline),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A stream that failed, said plainly on a plate.
class AdminErrorNotice extends StatelessWidget {
  final AppPalette palette;
  final String message;

  const AdminErrorNotice({super.key, required this.palette, required this.message});

  @override
  Widget build(BuildContext context) {
    return Plate(
      palette: palette,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, color: palette.inkSoft),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: Theme.of(context).textTheme.bodyLarge)),
        ],
      ),
    );
  }
}

class _AdminTopBar extends StatelessWidget implements PreferredSizeWidget {
  final AppPalette palette;
  final int index;
  final Axis axis;
  final bool showMark;
  final ValueChanged<Offset> onToggleAppearance;
  final VoidCallback? onLogout;

  const _AdminTopBar({
    required this.palette,
    required this.index,
    required this.axis,
    required this.showMark,
    required this.onToggleAppearance,
    required this.onLogout,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      leadingWidth: showMark ? 68 : null,
      leading: showMark ? Center(child: _BandMark(palette: palette, size: 36)) : null,
      titleSpacing: showMark ? 2 : Care.gutter,
      title: AdminPageTitle(index: index, axis: axis),
      actions: [
        _AppearanceToggle(isDark: palette.isDark, onToggle: onToggleAppearance),
        if (onLogout != null) IconButton(tooltip: 'Log out', onPressed: onLogout, icon: const Icon(Icons.logout_rounded)),
        const SizedBox(width: 8),
      ],
    );
  }
}

/// The page name in the top bar. Switching pages rolls it along [axis] in
/// the direction of travel: a later page comes in from below (or the
/// right) and the old name leaves the other way, so the title says where
/// you moved as well as where you are. The old name is gone before the new
/// one shows, so two titles never overlap; nothing is clipped, so a word
/// is never cut mid-slide. With animations removed it simply swaps.
class AdminPageTitle extends StatefulWidget {
  final int index;
  final Axis axis;

  const AdminPageTitle({super.key, required this.index, required this.axis});

  /// How far a new title travels on its way in. The old one leaves over
  /// half that, so it never crowds the mark beside it.
  static const Offset travelDown = Offset(0, 14);
  static const Offset travelAcross = Offset(24, 0);
  static const Duration enter = Duration(milliseconds: 340);
  static const Duration exit = Duration(milliseconds: 120);

  @override
  State<AdminPageTitle> createState() => _AdminPageTitleState();
}

class _AdminPageTitleState extends State<AdminPageTitle> {
  /// The new name holds for the first 30% (about the old one's exit), then
  /// slides and fades in together.
  static const _arrival = Interval(0.3, 1, curve: Curves.easeOut);
  static const _arrivalMove = Interval(0.3, 1, curve: Curves.easeOutCubic);

  bool _forward = true;

  @override
  void didUpdateWidget(AdminPageTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _forward = widget.index > oldWidget.index;
  }

  @override
  Widget build(BuildContext context) {
    final reduce = Care.reduceMotion(context);
    final step = widget.axis == Axis.vertical ? AdminPageTitle.travelDown : AdminPageTitle.travelAcross;
    final shift = _forward ? step : -step;

    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : AdminPageTitle.enter,
      reverseDuration: reduce ? Duration.zero : AdminPageTitle.exit,
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
      transitionBuilder: (child, animation) {
        final incoming = child.key == ValueKey(widget.index);
        final from = incoming ? shift : shift * -0.5;
        // Curves are applied here rather than through CurvedAnimation: the
        // switcher rebuilds its transitions on every build, and each
        // CurvedAnimation would leave a listener on the controller.
        return ExcludeSemantics(
          excluding: !incoming,
          child: FadeTransition(
            // In: waits out the old name's exit, then fades up as it
            // slides, so the travel is seen. Out: fades as it leaves.
            opacity: incoming ? animation.drive(CurveTween(curve: _arrival)) : animation,
            child: AnimatedBuilder(
              animation: animation,
              child: child,
              builder: (context, child) {
                // 0 at `from`, 1 at rest. Out runs in reverse and
                // accelerates away.
                final t = animation.value;
                final settled = incoming ? _arrivalMove.transform(t) : 1 - Curves.easeIn.transform(1 - t);
                return Transform.translate(offset: from * (1 - settled), child: child);
              },
            ),
          ),
        );
      },
      child: Semantics(
        key: ValueKey(widget.index),
        header: true,
        child: Text(adminDestinations[widget.index].label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

/// One press flips the console between light and dark. The icon shows
/// where a press takes you: the moon by day, the sun by night. On a switch
/// it turns like a dial, the old symbol turning away as the new one turns
/// in, the same way round.
class _AppearanceToggle extends StatelessWidget {
  final bool isDark;
  final ValueChanged<Offset> onToggle;

  const _AppearanceToggle({required this.isDark, required this.onToggle});

  static const Duration turn = Duration(milliseconds: 360);

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
      onPressed: () {
        final box = context.findRenderObject()! as RenderBox;
        onToggle(box.localToGlobal(box.size.center(Offset.zero)));
      },
      icon: AnimatedSwitcher(
        duration: Care.reduceMotion(context) ? Duration.zero : turn,
        transitionBuilder: (child, animation) {
          final incoming = child.key == ValueKey(isDark);
          // A quarter turn clockwise either way: in from -90°, out to
          // +90° (the outgoing symbol's animation runs in reverse).
          final turns = incoming ? Tween<double>(begin: -0.25, end: 0) : Tween<double>(begin: 0.25, end: 0);
          final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: eased.drive(Tween<double>(begin: 0.5, end: 1)),
              child: RotationTransition(turns: eased.drive(turns), child: child),
            ),
          );
        },
        child: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, key: ValueKey(isDark)),
      ),
    );
  }
}

/// The brand tile as the caregiver top bar sets it: solid ward color on the
/// pale day band, a pale tile on the deep night band.
class _BandMark extends StatelessWidget {
  final AppPalette palette;
  final double size;

  const _BandMark({required this.palette, required this.size});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      label: 'MediWrist',
      image: true,
      child: MediWristTile(
        size: size,
        color: p.isDark ? p.onBand : p.zone,
        glyphColor: p.isDark ? p.band : p.onZone,
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final AppPalette palette;
  final int index;
  final ValueChanged<int> onSelected;
  final String adminEmail;
  final VoidCallback onLogout;

  const _Sidebar({
    required this.palette,
    required this.index,
    required this.onSelected,
    required this.adminEmail,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return Container(
      width: 264,
      decoration: BoxDecoration(
        color: p.plate,
        border: Border(right: BorderSide(color: p.hairline)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // As tall as the band beside it, so the two tops line up; large
            // text may grow it.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    MediWristTile(size: 36, color: p.zone, glyphColor: p.onZone),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MediWrist', maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleMedium),
                          Text('Admin console', maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: p.hairline),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
                children: [
                  for (var i = 0; i < adminDestinations.length; i++)
                    _SidebarItem(
                      palette: p,
                      destination: adminDestinations[i],
                      selected: i == index,
                      onTap: () => onSelected(i),
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: p.hairline),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Signed in as', style: text.bodySmall),
                  const SizedBox(height: 2),
                  Text(
                    adminEmail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium!.copyWith(color: p.ink, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: onLogout,
                    icon: const Icon(Icons.logout_rounded, size: 20),
                    label: const Text('Log out'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A sidebar destination, lit the way the navigation bar's indicator is:
/// the lens pill behind the current page.
class _SidebarItem extends StatelessWidget {
  final AppPalette palette;
  final AdminDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarItem({required this.palette, required this.destination, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final label = Theme.of(context).textTheme.labelLarge!;
    final ink = selected ? p.onLens : p.inkSoft;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? p.lens : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Icon(selected ? destination.selectedIcon : destination.icon, size: 22, color: ink),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        destination.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: label.copyWith(color: selected ? p.onLens : p.ink, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks before signing the admin out, naming the account so a shared
/// computer never signs out the wrong person by surprise.
Future<bool> confirmAdminLogout(BuildContext context, String adminEmail) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Log out?'),
      content: Text(adminEmail.isEmpty ? 'You’ll need to sign in again to open the admin console.' : 'You’re signed in as $adminEmail.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
      ],
    ),
  );
  return confirmed == true;
}

/// Confirms an admin action. A destructive one takes the emergency-red
/// fill the caregiver side uses for deleting an account.
Future<bool> confirmAdminAction(
  BuildContext context,
  AppPalette palette, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: palette.dangerFill, foregroundColor: Colors.white)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}
