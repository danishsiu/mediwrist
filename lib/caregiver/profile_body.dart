import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/mediwrist_theme.dart';
import '../theme_controller.dart';
import '../vitals_service.dart';

/// The Profile tab, laid out as a profile summary:
/// - an identity window: the patient's photo (with a camera key to change
///   it), their name and age centred beside it, and their phone as a chip
///   that copies it with the Edit pencil at the right (the top bar already
///   names the page, so there is no second heading);
/// - one window per group, each titled inside: Emergency Contact (a
///   two-column grid), Appearance, Privacy and Account;
/// - Delete Account set apart below.
///
/// Editing swaps the Emergency Contact window for the form, set as wells
/// on the body like signing in. Pure presentation: ProfileScreen owns
/// loading, validation, saving, the photo picker, copying and the dialogs.
class ProfileBody extends StatelessWidget {
  final AppPalette palette;
  final String email;
  final TextEditingController nameController;
  final TextEditingController ageController;
  final TextEditingController contactController;
  final TextEditingController emergencyNameController;
  final TextEditingController emergencyContactController;
  final bool editing;
  final bool saving;
  final VoidCallback onToggleEditing;
  final VoidCallback onSave;
  final String selectedHueId;
  final AppBrightnessMode brightnessMode;
  final ValueChanged<String> onHueSelected;
  final ValueChanged<AppBrightnessMode> onBrightnessSelected;
  final bool shareDataWithAdmin;
  final bool requireLoginOnOpen;
  final ValueChanged<bool> onShareChanged;
  final ValueChanged<bool> onRequireLoginChanged;
  final VoidCallback onChangePassword;
  final VoidCallback onLogout;
  final VoidCallback onDeleteAccount;

  /// The patient's photo as image bytes; null shows their initial.
  final Uint8List? photo;

  /// A new photo is being saved or removed.
  final bool photoBusy;

  /// Opens the choice of a new photo. Without it there is no camera key.
  final VoidCallback? onChangePhoto;

  /// Copies the patient's phone number. Without it the chip is read-only.
  final ValueChanged<String>? onCopyPhone;

  /// The ranges that raise a reading alert for this patient. Without
  /// [onThresholdsChanged] there is no Alert Ranges window.
  final VitalThresholds? thresholds;

  /// The caregiver set these ranges themselves, so they can go back to the standard ones.
  final bool thresholdsCustom;
  final ValueChanged<VitalThresholds>? onThresholdsChanged;
  final VoidCallback? onThresholdsReset;

  /// The impact the wristband treats as a possible fall, in hundredths of
  /// a g, as last applied. Without [onFallImpactApply] there is no Fall
  /// Detection window.
  final int? fallImpact;

  /// Saves a new impact threshold. Steps only change a draft on screen;
  /// nothing reaches the band until Apply is pressed.
  final Future<void> Function(int hundredths)? onFallImpactApply;

  const ProfileBody({
    super.key,
    required this.palette,
    required this.email,
    required this.nameController,
    required this.ageController,
    required this.contactController,
    required this.emergencyNameController,
    required this.emergencyContactController,
    required this.editing,
    required this.saving,
    required this.onToggleEditing,
    required this.onSave,
    required this.selectedHueId,
    required this.brightnessMode,
    required this.onHueSelected,
    required this.onBrightnessSelected,
    required this.shareDataWithAdmin,
    required this.requireLoginOnOpen,
    required this.onShareChanged,
    required this.onRequireLoginChanged,
    required this.onChangePassword,
    required this.onLogout,
    required this.onDeleteAccount,
    this.photo,
    this.photoBusy = false,
    this.onChangePhoto,
    this.onCopyPhone,
    this.thresholds,
    this.thresholdsCustom = false,
    this.onThresholdsChanged,
    this.onThresholdsReset,
    this.fallImpact,
    this.onFallImpactApply,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final Widget details = editing ? _editForm(context) : _emergencyContact(context);
    return SingleChildScrollView(
      padding: Mw.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _IdentityWindow(
            palette: p,
            name: nameController.text.trim(),
            age: ageController.text.trim(),
            phone: contactController.text.trim(),
            photo: photo,
            photoBusy: photoBusy,
            onChangePhoto: onChangePhoto,
            onCopyPhone: onCopyPhone,
            // The one action that changes the summary, on the summary itself:
            // a pencil on the right of the box (a cross while editing).
            action: IconButton(
              tooltip: editing ? 'Cancel editing' : 'Edit details',
              onPressed: saving ? null : onToggleEditing,
              color: p.accent,
              icon: Icon(editing ? Icons.close_rounded : Icons.edit_outlined),
            ),
          ),
          const SizedBox(height: Mw.space4),
          // With animations removed, swap instantly: an AnimatedSize given
          // a zero duration relayouts itself mid-layout and throws.
          if (Mw.reduceMotion(context))
            details
          else
            AnimatedSize(duration: Mw.reveal, curve: Mw.settle, alignment: Alignment.topCenter, child: details),
          const SizedBox(height: Mw.space4),
          if (thresholds != null && onThresholdsChanged != null) ...[
            _alertRanges(context),
            const SizedBox(height: Mw.space4),
          ],
          if (fallImpact != null && onFallImpactApply != null) ...[
            _FallDetectionWindow(
              key: const ValueKey('fallDetection'),
              palette: p,
              applied: fallImpact!,
              onApply: onFallImpactApply!,
            ),
            const SizedBox(height: Mw.space4),
          ],
          _TitledWindow(
            palette: p,
            title: 'Appearance',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Light or Dark', style: text.bodySmall),
                const SizedBox(height: Mw.space2),
                // A segment with its icon needs about 115dp for "System" at
                // the current font size, and about 85dp without it. The
                // icons only repeat the words, so they go first; below that
                // the choices stack rather than break a label ("Syste/m").
                MwSegmented<AppBrightnessMode>(
                  palette: p,
                  segments: [
                    for (final mode in AppBrightnessMode.values)
                      MwSegment(value: mode, label: mode.label, icon: mode.icon),
                  ],
                  selected: brightnessMode,
                  onChanged: onBrightnessSelected,
                  iconsFrom: 400,
                  rowFrom: 280,
                  semanticSuffix: 'appearance',
                ),
                const SizedBox(height: Mw.space4),
                Text('Color Theme', style: text.bodySmall),
                const SizedBox(height: Mw.space2),
                _themeGrid(),
              ],
            ),
          ),
          const SizedBox(height: Mw.space4),
          _TitledWindow(
            palette: p,
            title: 'Privacy',
            child: Column(
              children: [
                _switchRow(
                  icon: Icons.visibility_outlined,
                  title: 'Share vitals with admin',
                  value: shareDataWithAdmin,
                  onChanged: onShareChanged,
                ),
                Divider(indent: _switchTextInset, color: p.hairline),
                _switchRow(
                  icon: Icons.lock_clock_outlined,
                  title: 'Ask for sign-in when the app opens',
                  value: requireLoginOnOpen,
                  onChanged: onRequireLoginChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: Mw.space4),
          _TitledWindow(
            palette: p,
            title: 'Account',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The caregiver's own login, said as theirs, so it can't be
                // read as the patient's address.
                if (email.isNotEmpty) ...[
                  Text('Signed in as $email', style: text.bodyMedium),
                  const SizedBox(height: Mw.space3),
                ],
                _AccountKey(
                  palette: p,
                  icon: Icons.lock_outline_rounded,
                  label: 'Change Password',
                  onTap: onChangePassword,
                ),
                const SizedBox(height: Mw.space3),
                _AccountKey(palette: p, icon: Icons.logout_rounded, label: 'Log Out', onTap: onLogout),
              ],
            ),
          ),
          // Deleting stands alone, well clear of its neighbours, and stays an
          // outline until it is pressed: it must never look like the default.
          const SizedBox(height: Mw.space8),
          _AccountKey(
            palette: p,
            icon: Icons.delete_outline_rounded,
            label: 'Delete Account',
            onTap: onDeleteAccount,
            destructive: true,
          ),
        ],
      ),
    );
  }

  /// The second contact as a two-column grid of labelled values, with the
  /// rule about the patient's own phone as a note underneath.
  Widget _emergencyContact(BuildContext context) {
    final p = palette;
    return _TitledWindow(
      key: const ValueKey('details'),
      palette: p,
      title: 'Emergency Contact',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FieldGrid(
            children: [
              _Field(
                palette: p,
                icon: Icons.person_outline_rounded,
                label: 'Contact Name',
                value: emergencyNameController.text.trim(),
              ),
              _Field(
                palette: p,
                icon: Icons.call_outlined,
                label: 'Contact Phone',
                value: emergencyContactController.text.trim(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The safe ranges for this patient, stepped up and down so a value can
  /// never be mistyped or leave the low above the high.
  Widget _alertRanges(BuildContext context) {
    final p = palette;
    final t = thresholds!;
    final change = onThresholdsChanged!;
    const gap = VitalThresholds.minHeartGap;
    return _TitledWindow(
      key: const ValueKey('alertRanges'),
      palette: p,
      title: 'Alert Ranges',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RangeStepper(
            palette: p,
            label: 'Heart Rate Low',
            unit: 'bpm',
            value: t.minHeartRate,
            step: 5,
            min: VitalThresholds.heartRateFloor,
            max: t.maxHeartRate - gap,
            onChanged: (v) => change(t.copyWith(minHeartRate: v)),
          ),
          Divider(color: p.hairline),
          _RangeStepper(
            palette: p,
            label: 'Heart Rate High',
            unit: 'bpm',
            value: t.maxHeartRate,
            step: 5,
            min: t.minHeartRate + gap,
            max: VitalThresholds.heartRateCeiling,
            onChanged: (v) => change(t.copyWith(maxHeartRate: v)),
          ),
          Divider(color: p.hairline),
          _RangeStepper(
            palette: p,
            label: 'Blood Oxygen Low',
            unit: '%',
            value: t.minSpo2,
            step: 1,
            min: VitalThresholds.spo2Floor,
            max: VitalThresholds.spo2Ceiling,
            onChanged: (v) => change(t.copyWith(minSpo2: v)),
          ),
          if (thresholdsCustom && onThresholdsReset != null) ...[
            const SizedBox(height: Mw.space2),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: onThresholdsReset, child: const Text('Reset to Standard Ranges')),
            ),
          ],
        ],
      ),
    );
  }

  /// Editing sets the details straight into the body as wells to write in,
  /// the same as signing in.
  Widget _editForm(BuildContext context) {
    final p = palette;
    Widget field(
      TextEditingController c,
      String label, {
      TextInputType? keyboard,
      String? helper,
      Iterable<String>? autofill,
      TextInputAction action = TextInputAction.next,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: Mw.space4),
        child: MwLabelledField(
          palette: p,
          label: label,
          onBody: true,
          field: TextField(
            controller: c,
            keyboardType: keyboard,
            textInputAction: action,
            autofillHints: autofill,
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(helperText: helper, helperMaxLines: 2),
          ),
        ),
      );
    }

    return AutofillGroup(
      key: const ValueKey('form'),
      child: MwOnBody(
        palette: p,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MwLegend('Edit Patient Details', palette: p),
            field(nameController, 'Patient Name', autofill: const [AutofillHints.name]),
            field(ageController, 'Age', keyboard: TextInputType.number),
            field(
              contactController,
              'Patient Phone',
              keyboard: TextInputType.phone,
              helper: 'Called automatically after a fall',
              autofill: const [AutofillHints.telephoneNumber],
            ),
            field(emergencyNameController, 'Second Contact Name'),
            field(
              emergencyContactController,
              'Second Contact Phone',
              keyboard: TextInputType.phone,
              action: TextInputAction.done,
            ),
            const SizedBox(height: Mw.space1),
            FilledButton(
              onPressed: saving ? null : onSave,
              child: saving
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: p.inkFaint),
                    )
                  : const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _themeGrid() {
    final p = palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        // A choice spends ~80dp on its swatch, padding and the tick the
        // chosen one carries, so two across only works while the longest
        // colourway name still fits in what is left. The choice-label test
        // lays out every colourway as the chosen one.
        final columns = constraints.maxWidth / scale >= 290 ? 2 : 1;
        const gap = Mw.space2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final option in AppPalettes.allFor(isDark: p.isDark))
              SizedBox(
                width: width,
                child: MwChoice(
                  palette: p,
                  // A key cap in the colourway itself, with its lip.
                  leading: _Swatch(option: option),
                  label: option.label,
                  semanticLabel: '${option.label} color theme',
                  selected: AppPalettes.resolve(selectedHueId).id == option.id,
                  showCheck: true,
                  onTap: () => onHueSelected(option.id),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _switchRow({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: MwGlyphWell(palette: palette, icon: icon),
      title: Text(title),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// Where a switch row's words start: the glyph and ListTile's gap after
/// it. The divider between rows starts there.
const double _switchTextInset = 40 + 16;

/// A window with its title printed inside at the top, the way each group
/// on the profile summary is set.
class _TitledWindow extends StatelessWidget {
  final AppPalette palette;
  final String title;
  final Widget child;

  const _TitledWindow({super.key, required this.palette, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return MwWindow(
      palette: palette,
      padding: const EdgeInsets.all(Mw.space5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
          const SizedBox(height: Mw.space4),
          child,
        ],
      ),
    );
  }
}

/// One range limit: its name, then the value between a minus and a plus
/// key. A key that would leave the allowed span is disabled.
class _RangeStepper extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final String unit;
  final int value;
  final int step;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  /// How the value is shown; the plain number when null.
  final String Function(int)? format;

  const _RangeStepper({
    this.format,
    required this.palette,
    required this.label,
    required this.unit,
    required this.value,
    required this.step,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    Widget key(IconData icon, String tip, int? next) {
      return Tooltip(
        message: tip,
        child: FilledButton(
          onPressed: next == null ? null : () => onChanged(next),
          style: MwKeys.face(p).copyWith(minimumSize: const WidgetStatePropertyAll(Size.square(48))),
          child: Icon(icon, size: 20),
        ),
      );
    }

    final lower = value - step >= min ? value - step : null;
    final higher = value + step <= max ? value + step : null;
    final shown = format?.call(value) ?? '$value';
    return Semantics(
      container: true,
      label: '$label, $shown $unit',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Mw.space2),
        child: Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: text.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: Mw.space1),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          MwFigure(
                            text: shown,
                            style: MwType.figure(p, size: 26, color: p.ink),
                            motion: MwFigureMotion.blur,
                          ),
                          const SizedBox(width: 3),
                          Text(unit, style: MwType.unit(p)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: Mw.space3),
            key(Icons.remove_rounded, 'Lower $label', lower),
            const SizedBox(width: Mw.space2),
            key(Icons.add_rounded, 'Raise $label', higher),
          ],
        ),
      ),
    );
  }
}

/// How hard a jolt starts a fall check. The steppers move a draft only;
/// the band keeps the applied value until Apply is pressed, and Undo puts
/// the draft back. A lower value catches softer falls but also more knocks.
class _FallDetectionWindow extends StatefulWidget {
  final AppPalette palette;
  final int applied;
  final Future<void> Function(int hundredths) onApply;

  const _FallDetectionWindow({super.key, required this.palette, required this.applied, required this.onApply});

  @override
  State<_FallDetectionWindow> createState() => _FallDetectionWindowState();
}

class _FallDetectionWindowState extends State<_FallDetectionWindow> {
  late int _draft = widget.applied;
  bool _applying = false;

  @override
  void didUpdateWidget(_FallDetectionWindow old) {
    super.didUpdateWidget(old);
    // A newly applied value becomes the starting point; an untouched draft follows it.
    if (old.applied != widget.applied && _draft == old.applied) _draft = widget.applied;
  }

  Future<void> _apply() async {
    setState(() => _applying = true);
    try {
      await widget.onApply(_draft);
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final text = Theme.of(context).textTheme;
    final changed = _draft != widget.applied;
    return _TitledWindow(
      palette: p,
      title: 'Fall Detection',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RangeStepper(
            palette: p,
            label: 'Impact Threshold',
            unit: 'g',
            value: _draft,
            step: FallSensitivity.step,
            min: FallSensitivity.floor,
            max: FallSensitivity.ceiling,
            format: FallSensitivity.label,
            onChanged: _applying ? (_) {} : (v) => setState(() => _draft = v),
          ),
          const SizedBox(height: Mw.space2),
          Text(
            changed
                ? 'Not applied yet. The wristband still uses ${FallSensitivity.label(widget.applied)} g.'
                : widget.applied == FallSensitivity.standard
                ? 'Standard setting.'
                : 'Standard is ${FallSensitivity.label(FallSensitivity.standard)} g.',
            style: text.bodySmall!.copyWith(color: changed ? p.ink : p.inkSoft),
          ),
          const SizedBox(height: Mw.space3),
          Wrap(
            spacing: Mw.space2,
            runSpacing: Mw.space2,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_draft != FallSensitivity.standard)
                TextButton(
                  onPressed: _applying ? null : () => setState(() => _draft = FallSensitivity.standard),
                  child: const Text('Use Standard'),
                ),
              if (changed)
                TextButton(
                  onPressed: _applying ? null : () => setState(() => _draft = widget.applied),
                  child: const Text('Undo'),
                ),
              FilledButton(
                onPressed: changed && !_applying ? _apply : null,
                style: MwKeys.primary(p),
                child: _applying
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: p.inkFaint),
                      )
                    : const Text('Apply'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Labelled values two to a row while every value still fits its column
/// on one line at the current text size, one to a row otherwise. A phone
/// number never breaks across lines, and the values keep one size.
class _FieldGrid extends StatelessWidget {
  final List<_Field> children;

  const _FieldGrid({required this.children});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double widthOf(String s, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: s, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = Mw.space4;
        final half = (constraints.maxWidth - gap) / 2;
        final room = half - _Field.lead;
        final fits = children.every(
          (f) => widthOf(f.shown, f.valueStyle(text)) <= room && widthOf(f.label, text.bodySmall) <= room,
        );
        final columns = fits ? 2 : 1;
        final width = columns == 2 ? half : constraints.maxWidth;
        return Wrap(
          spacing: gap,
          runSpacing: Mw.space4,
          children: [for (final c in children) SizedBox(width: width, child: c)],
        );
      },
    );
  }
}

/// One labelled value: a small glyph in front, then the label with the
/// value under it in one column, so the two always start on the same line.
/// An empty value reads as a quiet note, not as data.
class _Field extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final String label;
  final String value;

  const _Field({required this.palette, required this.icon, required this.label, required this.value});

  /// The glyph and the gap after it: where the label and value start.
  static const double lead = 18 + Mw.space2;

  String get shown => value.isEmpty ? 'Not set' : value;

  TextStyle? valueStyle(TextTheme text) =>
      value.isEmpty ? text.bodyMedium!.copyWith(color: palette.inkFaint) : text.titleMedium;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nudged down to sit on the label's line.
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: ExcludeSemantics(child: Icon(icon, size: 18, color: p.inkSoft)),
          ),
          const SizedBox(width: Mw.space2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.bodySmall),
                const SizedBox(height: Mw.space1),
                // Always one line, starting where the label starts. The grid
                // gives it a full row when it wouldn't fit half of one; only
                // at the very largest text sizes does it shrink to fit.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(shown, maxLines: 1, softWrap: false, style: valueStyle(text)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Who the profile is about: their photo beside their name and age, and
/// under them the patient's phone as a chip with the Edit pencil at the
/// right of the box. Side by side while the name
/// keeps a readable column, the photo above it otherwise.
class _IdentityWindow extends StatelessWidget {
  final AppPalette palette;
  final String name;
  final String age;
  final String phone;
  final Uint8List? photo;
  final bool photoBusy;
  final VoidCallback? onChangePhoto;
  final ValueChanged<String>? onCopyPhone;
  final Widget action;

  const _IdentityWindow({
    required this.action,
    required this.palette,
    required this.name,
    required this.age,
    required this.phone,
    required this.photo,
    required this.photoBusy,
    required this.onChangePhoto,
    required this.onCopyPhone,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final avatar = _Avatar(
      palette: p,
      initial: name.isNotEmpty ? name[0].toUpperCase() : '?',
      photo: photo,
      busy: photoBusy,
      onChange: onChangePhoto,
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name.isEmpty ? 'Unnamed Patient' : name,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: text.headlineSmall,
        ),
        const SizedBox(height: Mw.space1),
        Text(age.isEmpty ? 'Patient' : 'Patient, $age years', style: text.bodyLarge!.copyWith(color: p.inkSoft)),
      ],
    );

    return MwWindow(
      palette: p,
      padding: const EdgeInsets.all(Mw.space5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(1);
              if (constraints.maxWidth - _Avatar.size - Mw.space3 < 110 * scale) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    avatar,
                    const SizedBox(height: Mw.space4),
                    words,
                  ],
                );
              }
              // The name and age centred on the photo.
              return Row(
                children: [
                  avatar,
                  const SizedBox(width: Mw.space3),
                  Expanded(child: words),
                ],
              );
            },
          ),
          const SizedBox(height: Mw.space4),
          // The phone chip, and the Edit pencil on the right side of the box.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Its full width first; it only gives some up (with an ellipsis)
              // at the largest text sizes.
              Flexible(
                child: _PhoneChip(palette: p, phone: phone, onCopy: onCopyPhone),
              ),
              const SizedBox(width: Mw.space2),
              action,
            ],
          ),
        ],
      ),
    );
  }
}

/// The patient's photo pressed into a round well, or their initial when
/// there is none, with a small round camera key on its edge. The whole
/// photo is also a target for changing it.
class _Avatar extends StatelessWidget {
  final AppPalette palette;
  final String initial;
  final Uint8List? photo;
  final bool busy;
  final VoidCallback? onChange;

  const _Avatar({
    required this.palette,
    required this.initial,
    required this.photo,
    required this.busy,
    required this.onChange,
  });

  static const double size = 116;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final bytes = photo;

    final face = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: p.accentWash,
        shape: MwWellShape(radius: null, shade: p.shade, glint: p.glint, depth: 2.5),
      ),
      child: bytes == null
          ? Text(initial, style: text.headlineMedium!.copyWith(color: p.onAccentWash))
          : Padding(
              // The photo sits inside the well's rim, so the moulding shows.
              padding: const EdgeInsets.all(3),
              child: ClipOval(
                child: Image.memory(
                  bytes,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  cacheWidth: (size * dpr).round(),
                ),
              ),
            ),
    );

    return Semantics(
      image: bytes != null,
      label: bytes == null ? 'No profile photo' : 'Profile photo',
      child: SizedBox(
        width: size + 8,
        height: size + 8,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            GestureDetector(onTap: busy ? null : onChange, child: face),
            if (busy)
              SizedBox.square(
                dimension: size,
                child: Center(
                  child: SizedBox.square(
                    dimension: 28,
                    child: CircularProgressIndicator(strokeWidth: 3, color: p.accent),
                  ),
                ),
              ),
            if (onChange != null)
              Positioned(
                right: -2,
                bottom: -2,
                child: Tooltip(
                  message: 'Change profile photo',
                  child: FilledButton(
                    onPressed: busy ? null : onChange,
                    style: MwKeys.of(
                      face: p.key,
                      legend: p.onKey,
                      lipColor: p.keyLip,
                      disabledFace: p.groove,
                      disabledLegend: p.inkFaint,
                      radius: 999,
                      minimumSize: const Size(32, 32),
                      padding: EdgeInsets.zero,
                    ).copyWith(fixedSize: const WidgetStatePropertyAll(Size(32, 32))),
                    child: const Icon(Icons.photo_camera_outlined, size: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The patient's phone, the number the app calls after a fall, as a small
/// raised chip that copies it. Without a number it's a quiet recessed note
/// instead, since there's nothing to press.
class _PhoneChip extends StatelessWidget {
  final AppPalette palette;
  final String phone;
  final ValueChanged<String>? onCopy;

  const _PhoneChip({required this.palette, required this.phone, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    if (phone.isEmpty) {
      return DecoratedBox(
        decoration: ShapeDecoration(
          color: p.body,
          shape: MwWellShape(radius: null, shade: p.shade, glint: p.glint),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.phone_disabled_outlined, size: 18, color: p.inkSoft),
              const SizedBox(width: Mw.space2),
              Flexible(child: Text('No patient phone yet', style: text.labelMedium)),
            ],
          ),
        ),
      );
    }
    final copy = onCopy;
    return Tooltip(
      message: 'Copy phone number',
      child: FilledButton(
        onPressed: copy == null ? null : () => copy(phone),
        style: MwKeys.of(
          face: p.face,
          legend: p.ink,
          lipColor: p.lip,
          disabledFace: p.face,
          disabledLegend: p.ink,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
          textStyle: MwType.figure(p, size: 16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.call_outlined, size: 18, color: p.inkSoft),
            const SizedBox(width: Mw.space2),
            Flexible(child: Text(phone, maxLines: 1, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: Mw.space2),
            Icon(Icons.copy_rounded, size: 16, color: p.inkSoft),
          ],
        ),
      ),
    );
  }
}

/// A colourway's key colour as a small round cap with its lip, so the
/// swatch previews the thing the theme actually changes.
class _Swatch extends StatelessWidget {
  final AppPalette option;

  const _Swatch({required this.option});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 24,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: option.key,
          shape: MwKeyShape(radius: 12, lip: 2.5, lipColor: option.keyLip),
        ),
      ),
    );
  }
}

/// An account action as a raised key: its glyph, its name and where it
/// leads. The destructive one is an outline in red until pressed.
class _AccountKey extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  const _AccountKey({
    required this.palette,
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final color = destructive ? p.dangerInk : p.ink;
    final style = (destructive ? MwKeys.outlinedDanger(p) : MwKeys.face(p)).copyWith(
      padding: WidgetStateProperty.resolveWith((s) {
        final down = s.contains(WidgetState.pressed);
        return EdgeInsets.fromLTRB(
          Mw.gutter,
          Mw.space3 + (down ? Mw.lip - Mw.pressedLip : 0),
          Mw.space3,
          Mw.space3 + (down ? Mw.pressedLip : Mw.lip),
        );
      }),
    );
    return FilledButton(
      onPressed: onTap,
      style: style,
      child: Row(
        children: [
          Icon(icon, size: 22, color: destructive ? p.dangerInk : p.inkSoft),
          const SizedBox(width: Mw.space3),
          Expanded(
            child: Text(label, style: text.titleMedium!.copyWith(color: color)),
          ),
          Icon(Icons.chevron_right_rounded, color: destructive ? p.dangerInk : p.inkFaint),
        ],
      ),
    );
  }
}
