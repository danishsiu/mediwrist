import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../mediwrist_logo.dart';
import '../palette.dart';
import '../tokens.dart';
import '../molding.dart';
import 'controls.dart';
import 'indicators.dart';

/// The top of the unit: the brand plaque and the page's name, above a seam engraved across the body like the parting
/// line of a moulding. Once content scrolls beneath it, the seam deepens.
///
/// During a fall it says so in place of the page name, for the tabs that
/// don't already lead with the fall panel.
///
/// With [onOpenProfile] and [onLogout] it also carries the account button in
/// its right corner, a menu of the two.
class MwTopBar extends StatefulWidget implements PreferredSizeWidget {
  final AppPalette palette;
  final String title;

  /// A fall is active and this tab doesn't show the fall panel itself.
  final bool fall;

  final VoidCallback? onOpenProfile;
  final VoidCallback? onLogout;

  const MwTopBar({
    super.key,
    required this.palette,
    required this.title,
    this.fall = false,
    this.onOpenProfile,
    this.onLogout,
  });

  static const double _height = 64;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  State<MwTopBar> createState() => _MwTopBarState();
}

class _MwTopBarState extends State<MwTopBar> {
  ScrollNotificationObserverState? _observer;
  bool _scrolledUnder = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_onScroll);
    _observer = ScrollNotificationObserver.maybeOf(context);
    _observer?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(MwTopBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new tab opens at its top, and won't say so until it scrolls.
    if (oldWidget.title != widget.title) _scrolledUnder = false;
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll(ScrollNotification n) {
    // Only the tab's own page scroll counts, not a chart or a text field.
    if (n is! ScrollUpdateNotification || n.depth != 0 || n.metrics.axis != Axis.vertical) return;
    final under = n.metrics.extentBefore > 0;
    if (under != _scrolledUnder) setState(() => _scrolledUnder = under);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final text = Theme.of(context).textTheme;
    final duration = Mw.motion(context, Mw.stateChange);
    final fall = widget.fall;

    final Widget heading = fall
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, size: 24, color: p.bodyDangerInk),
              const SizedBox(width: Mw.space2),
              Text('Fall Detected', maxLines: 1, style: text.titleLarge!.copyWith(color: p.bodyDangerInk)),
            ],
          )
        : Text(widget.title, maxLines: 1, style: text.titleLarge!.copyWith(color: p.bodyInk));

    return Material(
      color: p.body,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: MwTopBar._height,
          child: Stack(
            // The plaque and title sit on the bar's centre line, not its top.
            alignment: AlignmentDirectional.centerStart,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Mw.gutter),
                child: Row(
                  children: [
                    const ExcludeSemantics(child: MediWristLogo(height: 30)),
                    const SizedBox(width: Mw.space3),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: duration,
                        layoutBuilder: (current, previous) =>
                            Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
                        child: Semantics(
                          key: ValueKey(fall ? '#fall' : widget.title),
                          header: true,
                          liveRegion: fall,
                          // Scales down rather than cutting the words off at
                          // the largest font settings.
                          child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: heading),
                        ),
                      ),
                    ),
                    if (widget.onOpenProfile != null && widget.onLogout != null) ...[
                      const SizedBox(width: Mw.space2),
                      MwAccountButton(palette: p, onOpenProfile: widget.onOpenProfile!, onLogout: widget.onLogout!),
                    ],
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: AnimatedContainer(
                  duration: duration,
                  height: _scrolledUnder ? 3 : 2,
                  child: MwEngravedRule(palette: p, height: 2, onBody: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _AccountChoice { profile, logout }

/// The account button in the top bar's corner: a plain person in a disc,
/// opening a menu with User Profile and Log Out. Log Out is still confirmed
/// by whoever handles it, since it stops this phone's fall monitoring.
class MwAccountButton extends StatelessWidget {
  final AppPalette palette;
  final VoidCallback onOpenProfile;
  final VoidCallback onLogout;

  const MwAccountButton({super.key, required this.palette, required this.onOpenProfile, required this.onLogout});

  static const double _size = 38;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;

    PopupMenuItem<_AccountChoice> item(_AccountChoice value, IconData icon, String label) => PopupMenuItem(
      value: value,
      height: Mw.target,
      child: Row(
        children: [
          Icon(icon, size: 22, color: p.inkSoft),
          const SizedBox(width: Mw.space3),
          Text(label, style: text.bodyLarge!.copyWith(color: p.ink)),
        ],
      ),
    );

    return PopupMenuButton<_AccountChoice>(
      tooltip: 'Account',
      position: PopupMenuPosition.under,
      padding: EdgeInsets.zero,
      onOpened: HapticFeedback.selectionClick,
      onSelected: (choice) => choice == _AccountChoice.profile ? onOpenProfile() : onLogout(),
      itemBuilder: (_) => [
        item(_AccountChoice.profile, Icons.person_outline_rounded, 'User Profile'),
        item(_AccountChoice.logout, Icons.logout_rounded, 'Log Out'),
      ],
      child: SizedBox.square(
        dimension: Mw.target,
        child: Center(
          child: SizedBox.square(
            dimension: _size,
            child: CustomPaint(painter: _AvatarPainter(disc: p.bodyInkFaint, figure: p.body)),
          ),
        ),
      ),
    );
  }
}

/// A head and shoulders cut out of a disc, the shoulders clipped by its edge.
class _AvatarPainter extends CustomPainter {
  final Color disc;
  final Color figure;

  const _AvatarPainter({required this.disc, required this.figure});

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final centre = Offset(r, r);
    final circle = Path()..addOval(Rect.fromCircle(center: centre, radius: r));
    canvas.drawPath(circle, Paint()..color = disc);
    final fill = Paint()..color = figure;
    canvas.drawCircle(Offset(r, r * 0.74), r * 0.33, fill);
    canvas.save();
    canvas.clipPath(circle);
    canvas.drawOval(Rect.fromCenter(center: Offset(r, r * 1.78), width: r * 1.36, height: r * 1.3), fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => old.disc != disc || old.figure != figure;
}

/// The docked navigation bar: five labelled selector keys on the body. The
/// current tab is latched down: the whole key (glyph and legend) sinks into
/// a well in the steel wash, with the lit lamp under its legend that every
/// latched choice carries. The others are bare legends. Labels always show,
/// since an unlabelled icon is a guess, and the Alerts indicator lights
/// during a fall so the emergency shows from every tab.
///
/// Built by hand rather than on Material's NavigationBar, whose pill behind
/// the icon was the one stock-looking part of the app.
class MwNavigationBar extends StatelessWidget {
  final AppPalette palette;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool alertLit;

  const MwNavigationBar({
    super.key,
    required this.palette,
    required this.selectedIndex,
    required this.onSelected,
    this.alertLit = false,
  });

  static const labels = ['Vitals', 'Trends', 'Alerts', 'Device', 'Profile'];

  static const _icons = [
    (Icons.monitor_heart_outlined, Icons.monitor_heart),
    (Icons.show_chart_rounded, Icons.show_chart_rounded),
    (Icons.notifications_none_rounded, Icons.notifications_rounded),
    (Icons.watch_outlined, Icons.watch),
    (Icons.person_outline_rounded, Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: palette.body,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MwEngravedRule(palette: palette, height: 2, onBody: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(Mw.space2, Mw.space1, Mw.space2, Mw.space2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: _NavKey(
                        palette: palette,
                        label: labels[i],
                        icon: _icons[i].$1,
                        selectedIcon: _icons[i].$2,
                        selected: i == selectedIndex,
                        lit: i == 2 && alertLit,
                        onTap: () {
                          if (i != selectedIndex) HapticFeedback.selectionClick();
                          onSelected(i);
                        },
                      ),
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

class _NavKey extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;

  /// The fall indicator on Alerts.
  final bool lit;
  final VoidCallback onTap;

  const _NavKey({
    required this.palette,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.lit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final states = {if (selected) WidgetState.selected};
    // Unlatched legends are printed on the body; the latched one sits in
    // its well.
    final labelStyle = NavigationBarTheme.of(
      context,
    ).labelTextStyle?.resolve(states)?.copyWith(color: selected ? p.onAccentWash : p.bodyInkSoft);
    final shape = MwWellShape(radius: Mw.wellRadius, shade: p.shade, glint: p.glint);
    final duration = Mw.motion(context, Mw.press * 2);

    Widget glyph = Icon(selected ? selectedIcon : icon, size: 24, color: selected ? p.onAccentWash : p.bodyInkSoft);
    if (lit) {
      glyph = Semantics(
        label: 'Fall alert, needs attention',
        child: Badge(smallSize: 10, backgroundColor: p.danger, child: glyph),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Mw.settle,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: ShapeDecoration(
          color: selected ? p.accentWash : p.body,
          shape: selected ? shape : const StadiumBorder(),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    glyph,
                    const SizedBox(height: Mw.space1),
                    // Scales down rather than cutting a label off at the
                    // largest font settings on a narrow phone.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, maxLines: 1, softWrap: false, style: labelStyle),
                    ),
                    const SizedBox(height: Mw.space1),
                    // The lamp keeps its room when it's out, so latching a
                    // tab never shifts its legend.
                    Opacity(
                      opacity: selected ? 1 : 0,
                      child: MwLatchLamp(color: p.onAccentWash),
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

/// Tabs change along one shared axis: moving right, the new tab arrives
/// from the right as the old one leaves to the left, and back again the
/// other way. Only the visible tab is ever built.
class MwTabSwitcher extends StatefulWidget {
  final int index;
  final Widget child;

  const MwTabSwitcher({super.key, required this.index, required this.child});

  @override
  State<MwTabSwitcher> createState() => _MwTabSwitcherState();
}

class _MwTabSwitcherState extends State<MwTabSwitcher> {
  late int _index = widget.index;
  double _direction = 1;

  @override
  void didUpdateWidget(MwTabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != _index) {
      _direction = widget.index > _index ? 1 : -1;
      _index = widget.index;
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ValueKey<int>(widget.index);
    return AnimatedSwitcher(
      duration: Mw.motion(context, Mw.tab),
      reverseDuration: Mw.motion(context, const Duration(milliseconds: 160)),
      switchInCurve: Mw.settle,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
      transitionBuilder: (child, animation) {
        final incoming = child.key == current;
        final slide = Tween<Offset>(
          begin: Offset((incoming ? 0.08 : -0.08) * _direction, 0),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: KeyedSubtree(key: current, child: widget.child),
    );
  }
}
