import 'package:flutter/material.dart';
import '../care_theme.dart';
import '../care_widgets.dart';
import '../theme_controller.dart';
import '../theme_palette.dart';

/// The Profile tab's layout: the patient's name card, their details
/// (read as a list, edited as a form), appearance, privacy and account.
///
/// Pure presentation — ProfileScreen owns loading, validation, saving and
/// the dialogs, and passes state and callbacks in.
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
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SingleChildScrollView(
      padding: Care.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _NameCard(palette: p, name: nameController.text.trim(), email: email),
          const SizedBox(height: Care.sectionGap),
          SectionHeader(
            'Patient information',
            palette: p,
            trailing: TextButton.icon(
              onPressed: saving ? null : onToggleEditing,
              icon: Icon(editing ? Icons.close_rounded : Icons.edit_outlined, size: 20),
              label: Text(editing ? 'Cancel' : 'Edit'),
            ),
          ),
          // With animations removed, swap instantly: an AnimatedSize given
          // a zero duration relayouts itself mid-layout and throws.
          if (Care.reduceMotion(context))
            editing ? _editForm(context) : _details(context)
          else
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Easing.emphasizedDecelerate,
              alignment: Alignment.topCenter,
              child: editing ? _editForm(context) : _details(context),
            ),
          const SizedBox(height: Care.sectionGap),
          SectionHeader('Appearance', palette: p),
          _appearance(context),
          const SizedBox(height: Care.sectionGap),
          SectionHeader('Privacy', palette: p),
          Plate(
            palette: p,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.visibility_outlined),
                  title: const Text('Share vitals with admin'),
                  value: shareDataWithAdmin,
                  onChanged: onShareChanged,
                ),
                Divider(indent: 56, color: p.hairline),
                SwitchListTile(
                  secondary: const Icon(Icons.lock_clock_outlined),
                  title: const Text('Ask for sign-in when the app opens'),
                  value: requireLoginOnOpen,
                  onChanged: onRequireLoginChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: Care.sectionGap),
          SectionHeader('Account', palette: p),
          Plate(
            palette: p,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _AccountRow(
                  palette: p,
                  icon: Icons.lock_outline_rounded,
                  label: 'Change password',
                  onTap: onChangePassword,
                ),
                Divider(indent: 56, color: p.hairline),
                _AccountRow(palette: p, icon: Icons.logout_rounded, label: 'Log out', onTap: onLogout),
                Divider(indent: 56, color: p.hairline),
                _AccountRow(
                  palette: p,
                  icon: Icons.delete_outline_rounded,
                  label: 'Delete account',
                  onTap: onDeleteAccount,
                  destructive: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _details(BuildContext context) {
    final p = palette;
    final rows = [
      ('Name', nameController.text),
      ('Age', ageController.text),
      ('Patient phone', contactController.text),
      ('Second contact', emergencyNameController.text),
      ('Second contact phone', emergencyContactController.text),
    ];
    return Plate(
      key: const ValueKey('details'),
      palette: p,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(indent: 16, color: p.hairline),
            _DetailRow(
              palette: p,
              label: rows[i].$1,
              value: rows[i].$2.trim(),
              note: i == 2 ? 'Called automatically after a fall' : null,
            ),
          ],
        ],
      ),
    );
  }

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
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: c,
          keyboardType: keyboard,
          textInputAction: action,
          autofillHints: autofill,
          style: Theme.of(context).textTheme.bodyLarge,
          decoration: InputDecoration(labelText: label, helperText: helper, helperMaxLines: 2),
        ),
      );
    }

    return Plate(
      key: const ValueKey('form'),
      palette: p,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            field(nameController, 'Patient name', autofill: const [AutofillHints.name]),
            field(ageController, 'Age', keyboard: TextInputType.number),
            field(
              contactController,
              'Patient phone',
              keyboard: TextInputType.phone,
              helper: 'Called automatically after a fall',
              autofill: const [AutofillHints.telephoneNumber],
            ),
            field(emergencyNameController, 'Second contact name'),
            field(
              emergencyContactController,
              'Second contact phone',
              keyboard: TextInputType.phone,
              action: TextInputAction.done,
            ),
            const SizedBox(height: 4),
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

  Widget _appearance(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return Plate(
      palette: p,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Light or dark', style: text.titleSmall),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              // A segment with its icon needs about 110dp for "System" at
              // the current font size, and about 80dp without it. The icons
              // only repeat the words, so they go first; below that the
              // labels would break mid-word ("Syste/m"), so the same choices
              // stack as a list instead.
              final room = constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
              if (room >= 240) {
                final withIcons = room >= 330;
                return SegmentedButton<AppBrightnessMode>(
                  showSelectedIcon: false,
                  segments: [
                    for (final mode in AppBrightnessMode.values)
                      ButtonSegment(
                        value: mode,
                        icon: withIcons ? Icon(mode.icon) : null,
                        label: Text(mode.label),
                      ),
                  ],
                  selected: {brightnessMode},
                  onSelectionChanged: (s) => onBrightnessSelected(s.first),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final mode in AppBrightnessMode.values) ...[
                    if (mode.index > 0) const SizedBox(height: 8),
                    _Choice(
                      palette: p,
                      leading: Icon(mode.icon, size: 22, color: mode == brightnessMode ? p.onLens : p.inkSoft),
                      label: mode.label,
                      semanticLabel: '${mode.label} appearance',
                      selected: mode == brightnessMode,
                      onTap: () => onBrightnessSelected(mode),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          Text('Color theme', style: text.titleSmall),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(1);
              final columns = constraints.maxWidth / scale >= 280 ? 2 : 1;
              const gap = 10.0;
              final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final option in AppPalettes.allFor(isDark: p.isDark))
                    SizedBox(
                      width: width,
                      child: _Choice(
                        palette: p,
                        leading: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: option.zone,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.plate, width: 2),
                            boxShadow: [BoxShadow(color: p.edge, spreadRadius: 1)],
                          ),
                        ),
                        label: option.label,
                        semanticLabel: '${option.label} color theme',
                        selected: AppPalettes.resolve(selectedHueId).id == option.id,
                        onTap: () => onHueSelected(option.id),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _NameCard extends StatelessWidget {
  final AppPalette palette;
  final String name;
  final String email;

  const _NameCard({required this.palette, required this.name, required this.email});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : (email.isNotEmpty ? email[0].toUpperCase() : '?');
    return Plate(
      palette: p,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: p.lens, borderRadius: Care.tileRadius(56)),
              child: Text(initial, style: text.headlineSmall!.copyWith(color: p.onLens)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Unnamed patient' : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(email, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final String value;
  final String? note;

  const _DetailRow({required this.palette, required this.label, required this.value, this.note});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final empty = value.isEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.bodySmall),
            const SizedBox(height: 2),
            Text(
              empty ? 'Not set' : value,
              style: text.bodyLarge!.copyWith(
                color: empty ? p.inkFaint : p.ink,
                fontWeight: empty ? FontWeight.w400 : FontWeight.w600,
              ),
            ),
            if (note != null) ...[const SizedBox(height: 2), Text(note!, style: text.bodySmall)],
          ],
        ),
      ),
    );
  }
}

/// One option in a set where exactly one is chosen — a color theme, or
/// the light/dark setting when it has to stack.
class _Choice extends StatelessWidget {
  final AppPalette palette;
  final Widget leading;
  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  const _Choice({
    required this.palette,
    required this.leading,
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(14);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: selected ? p.lens : p.plate,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? p.zone : p.edge, width: selected ? 2 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  leading,
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(label, style: text.titleSmall!.copyWith(color: selected ? p.onLens : p.ink)),
                  ),
                  if (selected) Icon(Icons.check_rounded, size: 20, color: p.onLens),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  const _AccountRow({
    required this.palette,
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final color = destructive ? p.dangerInk : p.ink;
    return ListTile(
      leading: Icon(icon, color: destructive ? p.dangerInk : p.inkSoft),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodyLarge!.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: p.inkFaint),
      onTap: onTap,
    );
  }
}
