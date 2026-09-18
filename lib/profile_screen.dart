import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'password_rule.dart';
import 'profile_service.dart';
import 'background_service.dart';
import 'care_errors.dart';
import 'care_theme.dart';
import 'care_widgets.dart';
import 'caregiver/profile_body.dart';
import 'theme_controller.dart';
import 'theme_palette.dart';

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

  /// The details as last loaded or saved. Cancelling an edit restores
  /// them, so the read-only list never shows text that was never saved.
  ProfileData _saved = ProfileData();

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

  void _fillControllers(ProfileData profile) {
    _nameController.text = profile.name;
    _ageController.text = profile.age == 0 ? '' : profile.age.toString();
    _contactController.text = profile.contactNumber;
    _emergencyNameController.text = profile.emergencyContactName;
    _emergencyContactController.text = profile.emergencyContactNumber;
  }

  Future<void> _loadData() async {
    try {
      final profile = await _service.fetchProfile();
      final settings = await _service.fetchSettings();
      if (!mounted) return;
      setState(() {
        _saved = profile;
        _fillControllers(profile);
        _settings = settings;
        _loading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = careErrorMessage(e, fallback: 'Check your connection and try again.');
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
    if (name.length > 60) return 'Patient name must be 60 characters or fewer';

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
        return 'Enter a valid patient phone number';
      }
    }

    final emergencyContact = _emergencyContactController.text.trim();
    if (emergencyContact.isNotEmpty) {
      final digitCount = emergencyContact.replaceAll(RegExp(r'[^0-9]'), '').length;
      if (!phonePattern.hasMatch(emergencyContact) || digitCount < 7) {
        return 'Enter a valid second contact phone number';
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
        _saved = profile;
        _editingInfo = false;
        _saving = false;
      });
      _showSnack('Profile updated');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack(
        careErrorMessage(e, fallback: "Couldn’t save the changes. Check your connection and try again."),
        isError: true,
      );
    }
  }

  void _toggleEditing() {
    setState(() {
      if (_editingInfo) _fillControllers(_saved);
      _editingInfo = !_editingInfo;
    });
  }

  Future<void> _updateSettings(SettingsData newSettings) async {
    setState(() => _settings = newSettings);
    try {
      await _service.saveSettings(newSettings);
    } catch (e) {
      _showSnack(
        careErrorMessage(e, fallback: "Couldn’t save that setting. Check your connection and try again."),
        isError: true,
      );
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    showCareSnack(
      context,
      AppThemeScope.of(context).palette,
      message,
      tone: isError ? SnackTone.error : SnackTone.info,
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change password'),
        scrollable: true,
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: currentController,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(labelText: 'Current password'),
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: newController,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                // The same rule as creating an account.
                decoration: const InputDecoration(
                  labelText: 'New password',
                  helperText: passwordRuleHint,
                  helperMaxLines: 2,
                ),
                validator: (v) => passwordProblem(v ?? ''),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await _service.changePassword(currentPassword: currentController.text, newPassword: newController.text);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _showSnack('Password changed');
              } catch (e) {
                _showSnack(
                  careErrorMessage(
                    e,
                    fallback: "Couldn’t change the password. Check your connection and try again.",
                    wrongPassword: "Your current password isn’t right. Check it and try again.",
                  ),
                  isError: true,
                );
              }
            },
            child: const Text('Change password'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    // No manual navigation needed — MyApp's StreamBuilder on
    // authStateChanges() swaps to AuthScreen automatically once signed out.
    if (await confirmCareLogout(context)) {
      await stopMonitoringService();
      await FirebaseAuth.instance.signOut();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final currentController = TextEditingController();
    final palette = AppThemeScope.of(context).palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('This permanently deletes your account and all vitals history. This cannot be undone.'),
            const SizedBox(height: 16),
            TextField(
              controller: currentController,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              decoration: const InputDecoration(labelText: 'Current password'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: palette.dangerFill, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await _service.deleteAccount(currentController.text);
        // StreamBuilder in MyApp handles the redirect to AuthScreen once
        // the user is deleted and signed out.
      } catch (e) {
        _showSnack(
          careErrorMessage(
            e,
            fallback: "Couldn’t delete the account. Check your connection and try again.",
            wrongPassword: "Your current password isn’t right. Check it and try again.",
          ),
          isError: true,
        );
      }
    }
  }

  /// Called when the caregiver picks a color theme — applies it
  /// immediately across the whole app (via [ThemeController.setTheme]) and
  /// persists the choice through the existing settings sync path.
  void _selectTheme(ThemeController themeController, String id) {
    themeController.setTheme(id);
    _updateSettings(_settings.copyWith(themeMode: id));
  }

  void _selectBrightness(ThemeController themeController, AppBrightnessMode mode) {
    themeController.setBrightnessMode(mode);
    _updateSettings(_settings.copyWith(brightnessMode: mode.id));
  }

  @override
  Widget build(BuildContext context) {
    final themeController = AppThemeScope.of(context);
    final palette = themeController.palette;

    if (_loading) {
      return SingleChildScrollView(
        padding: Care.page,
        child: LoadingNotice(palette: palette, label: 'Loading profile'),
      );
    }

    if (_loadError != null) {
      return _LoadError(
        palette: palette,
        message: _loadError!,
        onRetry: () {
          setState(() => _loading = true);
          _loadData();
        },
      );
    }

    return ProfileBody(
      palette: palette,
      email: _service.email ?? '',
      nameController: _nameController,
      ageController: _ageController,
      contactController: _contactController,
      emergencyNameController: _emergencyNameController,
      emergencyContactController: _emergencyContactController,
      editing: _editingInfo,
      saving: _saving,
      onToggleEditing: _toggleEditing,
      onSave: _savePersonalInfo,
      selectedHueId: themeController.themeId,
      brightnessMode: themeController.brightnessMode,
      onHueSelected: (id) => _selectTheme(themeController, id),
      onBrightnessSelected: (mode) => _selectBrightness(themeController, mode),
      shareDataWithAdmin: _settings.shareDataWithAdmin,
      requireLoginOnOpen: _settings.requireLoginOnOpen,
      onShareChanged: (v) => _updateSettings(_settings.copyWith(shareDataWithAdmin: v)),
      onRequireLoginChanged: (v) => _updateSettings(_settings.copyWith(requireLoginOnOpen: v)),
      onChangePassword: _showChangePasswordDialog,
      onLogout: _confirmLogout,
      onDeleteAccount: _confirmDeleteAccount,
    );
  }
}

class _LoadError extends StatelessWidget {
  final AppPalette palette;
  final String message;
  final VoidCallback onRetry;

  const _LoadError({required this.palette, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: Care.page,
      child: Plate(
        palette: palette,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Lamp(palette: palette, state: LampState.warn, size: 14),
            ),
            const SizedBox(height: 14),
            Text("Couldn’t load the profile", textAlign: TextAlign.center, style: text.titleMedium),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: text.bodyMedium),
            const SizedBox(height: 18),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
