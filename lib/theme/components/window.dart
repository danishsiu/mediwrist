import 'package:flutter/material.dart';
import '../molding.dart';
import '../palette.dart';
import '../tokens.dart';

/// A window recessed into the body: the one container readings, lists and
/// panels are read in. Windows sit in the body, never on it, and never
/// inside each other; a window with several parts divides them with rules.
///
/// A window that opens something ([onTap]) still reads as a window: what it
/// opens is promised by a raised key inside it.
class MwWindow extends StatelessWidget {
  final AppPalette palette;
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// A status tint for the recess: amber for caution, red for a fall.
  final Color? tint;

  /// An edge in a status colour, for a tinted window.
  final Color? edge;
  final double radius;
  final VoidCallback? onTap;

  const MwWindow({
    super.key,
    required this.palette,
    required this.child,
    this.padding = Mw.windowPadding,
    this.tint,
    this.edge,
    this.radius = Mw.windowRadius,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shape = MwWellShape.window(
      palette,
      radius: radius,
      side: edge == null ? BorderSide.none : BorderSide(color: edge!),
    );
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, customBorder: shape, child: content);
    }
    return Material(
      color: tint ?? palette.window,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      animationDuration: Mw.motion(context, Mw.stateChange),
      child: content,
    );
  }
}

/// Rows inside one window, divided by hairlines that start where the row's
/// words do.
class MwWindowRows extends StatelessWidget {
  final AppPalette palette;
  final List<Widget> children;

  /// Where the dividers start, from the window's leading edge.
  final double indent;

  const MwWindowRows({super.key, required this.palette, required this.children, this.indent = Mw.gutter});

  @override
  Widget build(BuildContext context) {
    return MwWindow(
      palette: palette,
      padding: const EdgeInsets.symmetric(vertical: Mw.space1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: indent, endIndent: Mw.gutter, color: palette.hairline),
            children[i],
          ],
        ],
      ),
    );
  }
}
