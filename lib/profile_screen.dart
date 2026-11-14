import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'password_rule.dart';
import 'profile_service.dart';
import 'background_service.dart';
import 'care_errors.dart';
import 'caregiver/profile_body.dart';
import 'theme_controller.dart';
import 'theme/mediwrist_theme.dart';
import 'vitals_service.dart';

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

  final VitalsService _vitals = VitalsService();

  /// The ranges that raise a reading alert, and whether the caregiver set
  /// them. Steps are shown at once and written once the taps pause.
  VitalThresholds? _thresholds;
  bool _thresholdsCustom = false;
  Timer? _thresholdsSave;

  /// The fall impact threshold as last applied, in hundredths of a g.
  int? _fallImpact;

  /// The patient's photo, loaded apart from the profile so a slow or
  /// missing picture never holds the page up.
  Uint8List? _photo;
  bool _photoBusy = false;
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
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    try {
      final photo = await _service.fetchPhoto();
      if (mounted) setState(() => _photo = photo);
    } catch (e) {
      // The initial stands in; the rest of the page doesn't depend on it.
      debugPrint('MediWrist: failed to load profile photo: $e');
    }
  }

  /// The largest photo kept. The picker already scales to 512px, so this
  /// only turns away something unusual (a huge PNG) before it's uploaded.
  static const int _maxPhotoBytes = 1024 * 1024;

  Future<void> _changePhoto() async {
    final palette = AppThemeScope.of(context).palette;
    final choice = await showModalBottomSheet<_PhotoChoice>(
      context: context,
      showDragHandle: true,
      backgroundColor: palette.body,
      builder: (ctx) => _PhotoSheet(palette: palette, canRemove: _photo != null),
    );
    if (choice == null || !mounted) return;

    if (choice == _PhotoChoice.remove) {
      setState(() => _photoBusy = true);
      try {
        await _service.removePhoto();
        if (mounted) setState(() => _photo = null);
      } catch (e) {
        _showSnack(careErrorMessage(e, fallback: "Couldn’t remove the photo. Check your connection and try again."), isError: true);
      } finally {
        if (mounted) setState(() => _photoBusy = false);
      }
      return;
    }

    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: choice == _PhotoChoice.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
        requestFullMetadata: false,
      );
    } on PlatformException catch (e) {
      _showSnack(
        e.code.contains('access_denied')
            ? 'MediWrist isn’t allowed to use the ${choice == _PhotoChoice.camera ? 'camera' : 'photos'}. Turn it on in Settings.'
            : 'Couldn’t open the ${choice == _PhotoChoice.camera ? 'camera' : 'photos'}. Try again.',
        isError: true,
      );
      return;
    }
    if (file == null || !mounted) return;

    setState(() => _photoBusy = true);
    try {
      final bytes = await file.readAsBytes();
      if (bytes.length > _maxPhotoBytes) {
        _showSnack('That photo is too large. Choose a smaller one.', isError: true);
        return;
      }
      await _service.savePhoto(bytes);
      if (mounted) setState(() => _photo = bytes);
      _showSnack('Profile photo updated');
    } catch (e) {
      _showSnack(careErrorMessage(e, fallback: "Couldn’t save the photo. Check your connection and try again."), isError: true);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _copyPhone(String phone) async {
    await Clipboard.setData(ClipboardData(text: phone));
    _showSnack('Phone number copied');
  }

  @override
  void dispose() {
    // Taps that haven't been written yet still count.
    if (_thresholdsSave?.isActive ?? false) {
      _thresholdsSave!.cancel();
      final pending = _thresholds;
      if (pending != null) unawaited(_vitals.savePersonalThresholds(pending).catchError((_) {}));
    }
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
      // The ranges are a bonus on this page: if they don't arrive, the
      // window is left out rather than holding the profile up.
      VitalThresholds? thresholds;
      var custom = false;
      try {
        thresholds = await _vitals.thresholdsStream().first.timeout(const Duration(seconds: 5));
        custom = await _vitals.hasPersonalThresholds();
      } catch (e) {
        debugPrint('MediWrist: failed to load alert ranges: $e');
      }
      int? fallImpact;
      try {
        fallImpact = await _vitals.fetchFallImpact().timeout(const Duration(seconds: 5));
      } catch (e) {
        debugPrint('MediWrist: failed to load fall detection setting: $e');
      }
      if (!mounted) return;
      setState(() {
        _saved = profile;
        _fillControllers(profile);
        _settings = settings;
        _thresholds = thresholds;
        _thresholdsCustom = custom;
        _fallImpact = fallImpact;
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

  void _changeThresholds(VitalThresholds next) {
    setState(() {
      _thresholds = next;
      _thresholdsCustom = true;
    });
    _thresholdsSave?.cancel();
    _thresholdsSave = Timer(const Duration(milliseconds: 700), () async {
      try {
        await _vitals.savePersonalThresholds(next);
      } catch (e) {
        _showSnack(
          careErrorMessage(e, fallback: 'Couldn’t save the alert ranges. Check your connection and try again.'),
          isError: true,
        );
      }
    });
  }

  Future<void> _resetThresholds() async {
    _thresholdsSave?.cancel();
    try {
      await _vitals.clearPersonalThresholds();
      // Read back what applies now: the admin's ranges, or the standard ones.
      final standard = await _vitals.thresholdsStream().first.timeout(const Duration(seconds: 5));
      if (!mounted) return;
      setState(() {
        _thresholds = standard;
        _thresholdsCustom = false;
      });
      _showSnack('Alert ranges reset');
    } catch (e) {
      _showSnack(
        careErrorMessage(e, fallback: 'Couldn’t reset the alert ranges. Check your connection and try again.'),
        isError: true,
      );
    }
  }

  Future<void> _applyFallImpact(int hundredths) async {
    try {
      await _vitals.applyFallImpact(hundredths);
      if (!mounted) return;
      setState(() => _fallImpact = hundredths);
      _showSnack('Fall detection set to ${FallSensitivity.label(hundredths)} g. The wristband takes it up within 20 seconds.');
    } catch (e) {
      _showSnack(
        careErrorMessage(e, fallback: 'Couldn’t apply the fall detection setting. Check your connection and try again.'),
        isError: true,
      );
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    showMwSnack(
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
        title: const Text('Change Password'),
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
              const SizedBox(height: Mw.space4),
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
        title: const Text('Delete Account?'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('This permanently deletes your account and all vitals history. This cannot be undone.'),
            const SizedBox(height: Mw.space4),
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
            style: MwKeys.danger(palette),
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
        padding: Mw.page,
        child: MwLoadingNotice(palette: palette, label: 'Loading profile'),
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
      photo: _photo,
      photoBusy: _photoBusy,
      onChangePhoto: _changePhoto,
      onCopyPhone: _copyPhone,
      thresholds: _thresholds,
      thresholdsCustom: _thresholdsCustom,
      onThresholdsChanged: _changeThresholds,
      onThresholdsReset: _resetThresholds,
      fallImpact: _fallImpact,
      onFallImpactApply: _applyFallImpact,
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
      padding: Mw.page,
      child: MwWindow(
        palette: palette,
        padding: const EdgeInsets.all(Mw.space5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MwGlyphWell(palette: palette, icon: Icons.warning_amber_rounded, color: palette.warnInk, fill: palette.warnWash),
                const SizedBox(width: Mw.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: Mw.space1),
                      Text("Couldn’t Load the Profile", style: text.titleSmall),
                      const SizedBox(height: Mw.space1),
                      Text(message, style: text.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Mw.space4),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

enum _PhotoChoice { gallery, camera, remove }

/// Where a new profile photo comes from, or taking the current one away.
class _PhotoSheet extends StatelessWidget {
  final AppPalette palette;
  final bool canRemove;

  const _PhotoSheet({required this.palette, required this.canRemove});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    Widget option(_PhotoChoice choice, IconData icon, String label, {bool destructive = false}) => ListTile(
      leading: MwGlyphWell(
        palette: p,
        icon: icon,
        color: destructive ? p.dangerInk : null,
        fill: destructive ? p.dangerWash : null,
      ),
      title: Text(label, style: destructive ? text.titleMedium!.copyWith(color: p.dangerInk) : text.titleMedium),
      onTap: () => Navigator.pop(context, choice),
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: Mw.space3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Mw.gutter + Mw.space1, 0, Mw.gutter, Mw.space2),
              child: Semantics(header: true, child: Text('Profile Photo', style: text.titleLarge)),
            ),
            option(_PhotoChoice.gallery, Icons.photo_library_outlined, 'Choose from Gallery'),
            option(_PhotoChoice.camera, Icons.photo_camera_outlined, 'Take a Photo'),
            if (canRemove) option(_PhotoChoice.remove, Icons.delete_outline_rounded, 'Remove Photo', destructive: true),
          ],
        ),
      ),
    );
  }
}
