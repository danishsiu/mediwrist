import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../molding.dart';
import '../palette.dart';
import '../theme_data.dart';
import '../tokens.dart';

/// A field with its name set above it rather than inside, so the name never
/// moves or shrinks as the caregiver types. The two are merged, so a screen
/// reader announces the field by its name. [onBody] for a form printed on
/// the body rather than inside a window.
class MwLabelledField extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final Widget field;
  final bool onBody;

  const MwLabelledField({
    super.key,
    required this.palette,
    required this.label,
    required this.field,
    this.onBody = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium!;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: Mw.space1, bottom: Mw.space2),
            child: Text(label, style: onBody ? style.copyWith(color: palette.bodyInkSoft) : style),
          ),
          field,
        ],
      ),
    );
  }
}

/// A group's legend, printed on the body above its window: small, muted,
/// Title Case like every header, the same for every section, with or without an action
/// beside it. Always one touch target tall, so a legend with a key lines up
/// with one without. At the largest text sizes the action drops under the
/// words rather than squeezing them mid-word.
class MwLegend extends StatelessWidget {
  final AppPalette palette;
  final String text;
  final Widget? trailing;

  const MwLegend(this.text, {super.key, required this.palette, this.trailing});

  @override
  Widget build(BuildContext context) {
    final label = Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: palette.bodyInkSoft)),
    );
    return Padding(
      padding: const EdgeInsets.only(left: Mw.space1),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Mw.target),
        child: trailing == null
            ? Align(alignment: Alignment.centerLeft, child: label)
            : Wrap(
                alignment: WrapAlignment.spaceBetween,
                runAlignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [label, trailing!],
              ),
      ),
    );
  }
}

/// One option in a set where exactly one is chosen. The others are raised
/// keys; the chosen one is latched down into a well in the accent, the way
/// a selector button on an appliance stays pressed.
class MwChoice extends StatelessWidget {
  final AppPalette palette;
  final Widget? leading;
  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  /// Centres the legend, for segments; choices in a list start it left.
  final bool centered;

  /// The tick on the chosen option, for lists where the well alone might
  /// not be read as "chosen".
  final bool showCheck;

  const MwChoice({
    super.key,
    required this.palette,
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
    this.leading,
    this.centered = false,
    this.showCheck = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    Widget legend(Color color) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: Mw.space3),
      child: Row(
        mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          if (leading case final lead?) ...[
            IconTheme.merge(data: IconThemeData(color: color, size: 22), child: lead),
            const SizedBox(width: Mw.space2),
          ],
          Flexible(
            fit: centered ? FlexFit.loose : FlexFit.tight,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: text.titleMedium!.copyWith(color: color),
            ),
          ),
          if (selected && showCheck) ...[
            const SizedBox(width: Mw.space2),
            Icon(Icons.check_rounded, size: 18, color: color),
          ],
        ],
      ),
    );

    void press() {
      if (!selected) HapticFeedback.selectionClick();
      onTap();
    }

    final shape = MwWellShape(radius: Mw.wellRadius, shade: p.shade, glint: p.glint);
    final Widget body = selected
        ? Material(
            key: const ValueKey('latched'),
            color: p.accentWash,
            shape: shape,
            child: InkWell(
              onTap: press,
              customBorder: shape,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Mw.keyHeight),
                // The latched key's lamp, lit in its legend colour under the
                // legend: a sunk key alone reads as dimmer than the raised
                // ones beside it, so the lamp is what says "this one is on".
                // It takes no width, so no label gives up room for it. Lists
                // with a tick use that instead.
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Center(widthFactor: 1, child: legend(p.onAccentWash)),
                    if (!showCheck) Positioned(bottom: 5, child: MwLatchLamp(color: p.onAccentWash)),
                  ],
                ),
              ),
            ),
          )
        : FilledButton(
            key: const ValueKey('raised'),
            onPressed: press,
            style: MwKeys.face(p).copyWith(
              padding: WidgetStateProperty.resolveWith((s) {
                final down = s.contains(WidgetState.pressed);
                return EdgeInsets.only(top: down ? Mw.lip - Mw.pressedLip : 0, bottom: down ? Mw.pressedLip : Mw.lip);
              }),
              minimumSize: const WidgetStatePropertyAll(Size(0, Mw.keyHeight)),
            ),
            child: legend(p.ink),
          );

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: AnimatedSwitcher(duration: Mw.motion(context, const Duration(milliseconds: 160)), child: body),
    );
  }
}

/// The indicator lamp in a latched key, like the lit strip in an
/// appliance's latching switch: a short bar in the legend's own colour, so
/// it clears the same contrast the words do. It marks the chosen segment
/// and the current tab.
class MwLatchLamp extends StatelessWidget {
  final Color color;

  const MwLatchLamp({super.key, required this.color});

  static const Key lampKey = ValueKey('mw-latch-lamp');

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        key: lampKey,
        width: 18,
        height: 3,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1.5)),
      ),
    );
  }
}

/// One segment of an [MwSegmented] control.
class MwSegment<T> {
  final T value;
  final String label;
  final IconData? icon;

  const MwSegment({required this.value, required this.label, this.icon});
}

/// A row of [MwChoice] keys, one latched. The icons only repeat the words,
/// so they go first when room runs short; past that the choices stack
/// rather than break a label across lines.
class MwSegmented<T> extends StatelessWidget {
  final AppPalette palette;
  final List<MwSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  /// Width (in dp at 1× text) needed to show the icons, and to sit in a row.
  final double iconsFrom;
  final double rowFrom;

  /// What a screen reader adds after each label, e.g. "appearance".
  final String? semanticSuffix;

  const MwSegmented({
    super.key,
    required this.palette,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.iconsFrom = 320,
    this.rowFrom = 240,
    this.semanticSuffix,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
        final icons = room >= iconsFrom;
        final row = room >= rowFrom;
        final keys = [
          for (final s in segments)
            MwChoice(
              palette: palette,
              leading: icons && s.icon != null ? Icon(s.icon) : null,
              label: s.label,
              semanticLabel: semanticSuffix == null ? s.label : '${s.label} $semanticSuffix',
              selected: s.value == selected,
              centered: row,
              onTap: () => onChanged(s.value),
            ),
        ];
        if (!row) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < keys.length; i++) ...[if (i > 0) const SizedBox(height: Mw.space2), keys[i]],
            ],
          );
        }
        return Row(
          children: [
            for (var i = 0; i < keys.length; i++) ...[
              if (i > 0) const SizedBox(width: Mw.space2),
              Expanded(child: keys[i]),
            ],
          ],
        );
      },
    );
  }
}
