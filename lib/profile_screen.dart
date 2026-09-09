import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'profile_service.dart';
import 'background_service.dart';
import 'app_theme.dart';
import 'theme_controller.dart';
import 'theme_palette.dart';
import 'glass_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _service = ProfileService();

  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _contactController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyContactController = TextEditingController();

  SettingsData _settings = SettingsData();
  bool _loading = true;
  bool _editingInfo = false;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _contactController.dispose();
    _emergencyNameController.dispose();
    _emergencyContactController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final profile = await _service.fetchProfile();
      final settings = await _service.fetchSettings();
      if (!mounted) return;
      setState(() {
        _nameController.text = profile.name;
        _ageController.text = profile.age == 0 ? '' : profile.age.toString();
        _contactController.text = profile.contactNumber;
        _emergencyNameController.text = profile.emergencyContactName;
        _emergencyContactController.text = profile.emergencyContactNumber;
        _settings = settings;
        _loading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e.toString();
      });
    }
  }

  /// Returns an error message if the form has invalid input, or null if
  /// everything looks reasonable. Keeps validation logic separate from
  /// the save flow so it's easy to extend.
  String? _validateProfileInput() {
    final name = _nameController.text.trim();
    final ageText = _ageController.text.trim();
    final contact = _contactController.text.trim();

    if (name.isEmpty) return 'Patient name is required';
    if (name.length > 60) return 'Patient name is too long';

    if (ageText.isNotEmpty) {
      final age = int.tryParse(ageText);
      if (age == null) return 'Age must be a number';
      if (age < 0 || age > 120) return 'Age must be between 0 and 120';
    }

    // Loose but real check: digits, spaces, +, -, ( ) only, and at
    // least 7 digits — catches obvious garbage without being overly
    // strict about international formats.
    final phonePattern = RegExp(r'^[0-9+\-\s()]+$');
    if (contact.isNotEmpty) {
      final digitCount = contact.replaceAll(RegExp(r'[^0-9]'), '').length;
      if (!phonePattern.hasMatch(contact) || digitCount < 7) {
        return 'Enter a valid patient contact number';
      }
    }

    final emergencyContact = _emergencyContactController.text.trim();
    if (emergencyContact.isNotEmpty) {
      final digitCount = emergencyContact.replaceAll(RegExp(r'[^0-9]'), '').length;
      if (!phonePattern.hasMatch(emergencyContact) || digitCount < 7) {
        return 'Enter a valid secondary contact number';
      }
    }

    return null;
  }

  Future<void> _savePersonalInfo() async {
    final validationError = _validateProfileInput();
    if (validationError != null) {
      _showSnack(validationError, isError: true);
      return;
    }

    setState(() => _saving = true);
    final profile = ProfileData(
      name: _nameController.text.trim(),
      age: int.tryParse(_ageController.text.trim()) ?? 0,
      contactNumber: _contactController.text.trim(),
      emergencyContactName: _emergencyNameController.text.trim(),
      emergencyContactNumber: _emergencyContactController.text.trim(),
    );
    try {
      await _service.saveProfile(profile);
      if (!mounted) return;
      setState(() {
        _editingInfo = false;
        _saving = false;
      });
      _showSnack('Profile updated');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack('Failed to save: $e', isError: true);
    }
  }

  Future<void> _updateSettings(SettingsData newSettings) async {
    setState(() => _settings = newSettings);
    try {
      await _service.saveSettings(newSettings);
    } catch (e) {
      _showSnack('Failed to save settings: $e', isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final palette = AppThemeScope.of(context).palette;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : palette.primary,
      ),
    );
  }

  /// Shared field styling for dialog text inputs — mirrors _infoField's
  /// palette wiring so dialog content stays as legible as the rest of the
  /// glass-styled UI.
  InputDecoration _dialogFieldDecoration(AppPalette palette, String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: palette.slate),
      floatingLabelStyle: TextStyle(color: palette.primary),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: palette.primaryMist)),
      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: palette.primary, width: 1.5)),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final palette = AppThemeScope.of(context).palette;
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => GlassDialog(
        palette: palette,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Change Password', style: TextStyle(color: palette.foreground, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 18),
              TextFormField(
                controller: currentController,
                obscureText: true,
                style: TextStyle(color: palette.foreground),
                decoration: _dialogFieldDecoration(palette, 'Current password'),
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              ),
              TextFormField(
                controller: newController,
                obscureText: true,
                style: TextStyle(color: palette.foreground),
                decoration: _dialogFieldDecoration(palette, 'New password'),
                validator: (v) =>
                (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text('Cancel', style: TextStyle(color: palette.slate)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: palette.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      try {
                        await _service.changePassword(
                          currentPassword: currentController.text,
                          newPassword: newController.text,
                        );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _showSnack('Password changed successfully');
                      } catch (e) {
                        _showSnack('Failed: $e', isError: true);
                      }
                    },
                    child: const Text('Update', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final palette = AppThemeScope.of(context).palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => GlassDialog(
        palette: palette,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Log out?', style: TextStyle(color: palette.foreground, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text('You will need to sign in again to view your vitals.', style: TextStyle(color: palette.slate)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Cancel', style: TextStyle(color: palette.slate)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: palette.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Log out', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    // No manual navigation needed — MyApp's StreamBuilder on
    // authStateChanges() swaps to AuthScreen automatically once signed out.
    if (confirmed == true) {
      await stopMonitoringService();
      await FirebaseAuth.instance.signOut();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final currentController = TextEditingController();
    final palette = AppThemeScope.of(context).palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => GlassDialog(
        palette: palette,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Delete account', style: TextStyle(color: palette.foreground, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(
              'This permanently deletes your account and all vitals history. This cannot be undone.',
              style: TextStyle(color: palette.slate),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: currentController,
              obscureText: true,
              style: TextStyle(color: palette.foreground),
              decoration: _dialogFieldDecoration(palette, 'Confirm password'),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Cancel', style: TextStyle(color: palette.slate)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Delete', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      try {
        await _service.deleteAccount(currentController.text);
        // StreamBuilder in MyApp handles the redirect to AuthScreen once
        // the user is deleted and signed out.
      } catch (e) {
        _showSnack('Failed to delete account: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeController = AppThemeScope.of(context);
    final palette = themeController.palette;

    if (_loading) {
      return Center(child: CircularProgressIndicator(color: palette.primary));
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 48),
              const SizedBox(height: 16),
              Text('Could not load your profile',
                  style: TextStyle(color: palette.foreground, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text(_loadError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.slate, fontSize: 12)),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: palette.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: () {
                  setState(() => _loading = true);
                  _loadData();
                },
                child: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    final initials = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()[0].toUpperCase()
        : (_service.email?.substring(0, 1).toUpperCase() ?? '?');

    return SingleChildScrollView(
      // Matches the other tabs; the page title now lives in the shared
      // header rather than being repeated at the top of each scroll body.
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Identity card — horizontal layout: avatar, then name/email.
          GlassCard(
            palette: palette,
            padding: const EdgeInsets.all(16),
            borderRadius: BorderRadius.circular(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: palette.primaryGradient,
                  ),
                  child: CircleAvatar(
                    radius: 28,
                    // Punches back to the page's own background so the ring
                    // above reads as a gradient outline, not a white disc
                    // floating on a dark card.
                    backgroundColor: palette.isDark ? palette.bgMid : Colors.white,
                    child: Text(
                      initials,
                      style: GoogleFonts.sora(fontSize: 20, color: palette.primary, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nameController.text.isEmpty ? 'Unnamed Patient' : _nameController.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: palette.foreground),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _service.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: palette.slate, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          _sectionLabel(palette, 'Appearance'),
          const SizedBox(height: 10),
          _brightnessSelector(palette, themeController),
          const SizedBox(height: 12),
          _themeSwatchGrid(palette, themeController),
          const SizedBox(height: 20),

          _sectionLabel(
            palette,
            'Patient Information',
            trailing: IconButton(
              icon: Icon(_editingInfo ? Icons.close : Icons.edit_outlined, color: palette.primary, size: 20),
              tooltip: _editingInfo ? 'Cancel editing' : 'Edit patient information',
              onPressed: () => setState(() => _editingInfo = !_editingInfo),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ),
          const SizedBox(height: 10),
          _groupedCard(palette, [
            _infoField(palette, 'Patient Name', _nameController, enabled: _editingInfo),
            _infoField(palette, 'Patient Age', _ageController, enabled: _editingInfo, keyboardType: TextInputType.number),
            _infoField(palette, 'Patient Contact Number (used for auto-call)', _contactController, enabled: _editingInfo, keyboardType: TextInputType.phone),
            _infoField(palette, 'Secondary Contact Name', _emergencyNameController, enabled: _editingInfo),
            _infoField(palette, 'Secondary Contact Number', _emergencyContactController, enabled: _editingInfo, keyboardType: TextInputType.phone),
            if (_editingInfo)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: palette.primaryGradient,
                      boxShadow: palette.buttonShadow(palette.primary),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _saving ? null : _savePersonalInfo,
                        child: Center(
                          child: _saving
                              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : Text('Save Changes', style: GoogleFonts.sora(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 20),

          _sectionLabel(palette, 'Privacy'),
          const SizedBox(height: 10),
          _groupedCard(palette, [
            _switchRow(
              palette,
              icon: Icons.visibility_outlined,
              label: 'Share vitals with admin',
              value: _settings.shareDataWithAdmin,
              onChanged: (v) => _updateSettings(_settings.copyWith(shareDataWithAdmin: v)),
            ),
            _divider(palette),
            _switchRow(
              palette,
              icon: Icons.lock_clock_outlined,
              label: 'Require login on app open',
              value: _settings.requireLoginOnOpen,
              onChanged: (v) => _updateSettings(_settings.copyWith(requireLoginOnOpen: v)),
            ),
          ]),
          const SizedBox(height: 20),

          _sectionLabel(palette, 'Account'),
          const SizedBox(height: 10),
          _groupedCard(palette, [
            _navRow(palette, Icons.lock_outline_rounded, 'Change Password', palette.primary, _showChangePasswordDialog),
            _divider(palette),
            _navRow(palette, Icons.logout_rounded, 'Log out', palette.primary, _confirmLogout),
            _divider(palette),
            _navRow(palette, Icons.delete_outline_rounded, 'Delete Account', AppColors.danger, _confirmDeleteAccount),
          ]),
        ],
      ),
    );
  }

  /// Called when the user taps a theme swatch — applies it immediately
  /// across the whole app (via [ThemeController.setTheme]) and persists
  /// the choice through the existing settings sync path.
  void _selectTheme(ThemeController themeController, String id) {
    themeController.setTheme(id);
    _updateSettings(_settings.copyWith(themeMode: id));
  }

  void _selectBrightness(ThemeController themeController, AppBrightnessMode mode) {
    themeController.setBrightnessMode(mode);
    _updateSettings(_settings.copyWith(brightnessMode: mode.id));
  }

  /// Light / Dark / System selector. Brightness is a separate axis from
  /// the color theme below, so switching to Dark keeps whichever hue the
  /// patient already chose.
  Widget _brightnessSelector(AppPalette palette, ThemeController themeController) {
    final selected = themeController.brightnessMode;

    return GlassCard(
      palette: palette,
      padding: const EdgeInsets.all(5),
      borderRadius: BorderRadius.circular(18),
      blur: 12,
      child: SizedBox(
        height: 62,
        child: LayoutBuilder(
          builder: (context, constraints) {
            const modes = AppBrightnessMode.values;
            final slotWidth = constraints.maxWidth / modes.length;
            return Stack(
              alignment: Alignment.center,
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  left: slotWidth * modes.indexOf(selected),
                  width: slotWidth,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: palette.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: palette.buttonShadow(palette.primary),
                    ),
                  ),
                ),
                Row(
                  children: modes.map((mode) {
                    final isSelected = mode == selected;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _selectBrightness(themeController, mode),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              mode.icon,
                              size: 19,
                              color: isSelected ? Colors.white : palette.slate,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              mode.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected ? Colors.white : palette.foreground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// 2-column grid of selectable theme swatches shown in the Appearance
  /// section — each is a small gradient preview + label, with the active
  /// one highlighted. Previews resolve at the current brightness, so a
  /// swatch shows the theme as it will actually look once applied.
  Widget _themeSwatchGrid(AppPalette palette, ThemeController themeController) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 2.4,
      children: AppPalettes.allFor(isDark: palette.isDark).map((p) {
        final isSelected = themeController.themeId == p.id;
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _selectTheme(themeController, p.id),
          child: GlassCard(
            palette: palette,
            padding: const EdgeInsets.all(12),
            borderRadius: BorderRadius.circular(16),
            blur: 10,
            borderColor: isSelected ? p.primary : palette.glassBorder,
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: p.primaryGradient,
                    border: isSelected ? Border.all(color: palette.foreground.withValues(alpha: 0.5), width: 2) : null,
                  ),
                  child: isSelected
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                      : null,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    p.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? p.primary : palette.foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Small gray caption sitting above a grouped card — matches the
  /// reference's "ACCOUNT" / "PREFERENCES" style section labels,
  /// instead of the old bold title living inside the card itself.
  Widget _sectionLabel(AppPalette palette, String text, {Widget? trailing}) {
    return Row(
      children: [
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: palette.slate, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        if (trailing != null) ...[const Spacer(), trailing],
      ],
    );
  }

  /// Frosted-glass card holding a set of rows — no header inside, since
  /// the section label now lives above it.
  Widget _groupedCard(AppPalette palette, List<Widget> children) {
    return GlassCard(
      palette: palette,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      borderRadius: BorderRadius.circular(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _divider(AppPalette palette) => Divider(height: 1, color: palette.primaryMist.withValues(alpha: 0.6));

  /// Navigation-style row: icon circle, label, trailing chevron — the
  /// reference's core repeated pattern for tappable settings rows.
  Widget _navRow(AppPalette palette, IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color == AppColors.danger ? AppColors.danger : palette.foreground, fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios_rounded, color: palette.slateLight, size: 14),
          ],
        ),
      ),
    );
  }

  /// Same row shape as _navRow, but with a Switch instead of a chevron
  /// — used for the two boolean Privacy settings.
  Widget _switchRow(
    AppPalette palette, {
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: palette.primarySoft, shape: BoxShape.circle),
            child: Icon(icon, color: palette.primary, size: 17),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.foreground, fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
          ),
          const SizedBox(width: 8),
          Switch(value: value, onChanged: onChanged, activeThumbColor: palette.primary),
        ],
      ),
    );
  }

  Widget _infoField(
      AppPalette palette,
      String label,
      TextEditingController controller, {
        required bool enabled,
        TextInputType? keyboardType,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        style: TextStyle(color: palette.foreground, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: palette.slate, fontSize: 12.5),
          filled: true,
          fillColor: enabled ? palette.glassSurface : palette.glassSurface.withValues(alpha: palette.isDark ? 0.03 : 0.35),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: palette.primaryMist)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: palette.primary, width: 1.5)),
          disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: palette.primaryMist)),
          isDense: true,
        ),
      ),
    );
  }
}