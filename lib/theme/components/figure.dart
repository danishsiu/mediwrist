import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../tokens.dart';

/// A measured figure whose changed digits roll: the old digit leaves
/// upward as the new one arrives from below, and a digit that didn't change
/// holds still. A value never counts through numbers that weren't measured;
/// 72 becomes 74 in one move, not 73 on the way.
///
/// Digits are matched from the right, so 99 becoming 100 rolls the tens and
/// units and brings the hundreds in on its own.
///
/// [MwFigureMotion.blur] swaps a changed digit in place instead: the old one
/// softens out of focus as the new one sharpens in, with no movement. The
/// Profile steppers use it, since a value the caregiver sets isn't a reading
/// arriving.
class MwFigure extends StatelessWidget {
  final String text;
  final TextStyle style;
  final MwFigureMotion motion;

  const MwFigure({super.key, required this.text, required this.style, this.motion = MwFigureMotion.roll});

  @override
  Widget build(BuildContext context) {
    final duration = Mw.motion(context, Mw.digit);
    final chars = text.characters.toList();
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            for (var i = 0; i < chars.length; i++)
              _Digit(
                // Keyed by place from the right, so a place keeps its roller.
                key: ValueKey(chars.length - i),
                char: chars[i],
                style: style,
                duration: duration,
                motion: motion,
              ),
          ],
        ),
      ),
    );
  }
}

/// How a changed digit gives way to the new one.
enum MwFigureMotion { roll, blur }

class _Digit extends StatelessWidget {
  final String char;
  final TextStyle style;
  final Duration duration;
  final MwFigureMotion motion;

  const _Digit({super.key, required this.char, required this.style, required this.duration, required this.motion});

  /// How far out of focus a digit is at the start of its swap.
  static const double _blurSigma = 5;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Mw.settle,
        switchOutCurve: Mw.settle,
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.bottomCenter, children: [...previous, ?current]),
        transitionBuilder: (child, animation) {
          if (motion == MwFigureMotion.blur) {
            return FadeTransition(
              opacity: animation,
              child: AnimatedBuilder(
                animation: animation,
                child: child,
                builder: (context, child) {
                  final sigma = (1 - animation.value) * _blurSigma;
                  if (sigma < 0.01) return child!;
                  return ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal),
                    child: child,
                  );
                },
              ),
            );
          }
          final incoming = child.key == ValueKey(char);
          final offset = Tween<Offset>(
            begin: Offset(0, incoming ? 0.6 : -0.6),
            end: Offset.zero,
          ).animate(animation);
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: offset, child: child),
          );
        },
        child: Text(char, key: ValueKey(char), style: style, maxLines: 1, softWrap: false),
      ),
    );
  }
}
