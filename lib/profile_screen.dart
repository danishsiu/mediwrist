import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'profile_service.dart';
import 'background_service.dart';
import 'app_theme.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : AppColors.violet,
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Change Password', style: TextStyle(color: AppColors.midnight)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: currentController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current password'),
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              ),
              TextFormField(
                controller: newController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
                validator: (v) =>
                (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.violet, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Log out?', style: TextStyle(color: AppColors.midnight)),
        content: const Text('You will need to sign in again to view your vitals.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.violet, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out', style: TextStyle(color: Colors.white)),
          ),
        ],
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete account', style: TextStyle(color: AppColors.midnight)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'This permanently deletes your account and all vitals history. This cannot be undone.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: currentController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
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
        _showSnack('Failed to delete account: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.violet));
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 48),
              const SizedBox(height: 16),
              Text('Could not load your profile',
                  style: TextStyle(color: AppColors.midnight, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text(_loadError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.slate, fontSize: 12)),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.violet, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text('Profile', style: AppText.theme.headlineMedium),
          const SizedBox(height: 20),

          // Identity card — horizontal layout: avatar, then name/email.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [AppColors.violet, Color(0xFF6D28D9)]),
                  ),
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    child: Text(
                      initials,
                      style: GoogleFonts.sora(fontSize: 20, color: AppColors.violet, fontWeight: FontWeight.w700),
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
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.midnight),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _service.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.slate, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          _sectionLabel(
            'Patient Information',
            trailing: IconButton(
              icon: Icon(_editingInfo ? Icons.close : Icons.edit_outlined, color: AppColors.violet, size: 20),
              onPressed: () => setState(() => _editingInfo = !_editingInfo),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ),
          const SizedBox(height: 10),
          _groupedCard([
            _infoField('Patient Name', _nameController, enabled: _editingInfo),
            _infoField('Patient Age', _ageController, enabled: _editingInfo, keyboardType: TextInputType.number),
            _infoField('Patient Contact Number (used for auto-call)', _contactController, enabled: _editingInfo, keyboardType: TextInputType.phone),
            _infoField('Secondary Contact Name', _emergencyNameController, enabled: _editingInfo),
            _infoField('Secondary Contact Number', _emergencyContactController, enabled: _editingInfo, keyboardType: TextInputType.phone),
            if (_editingInfo)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(colors: [AppColors.violet, Color(0xFF6D28D9)]),
                      boxShadow: [BoxShadow(color: AppColors.violet.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))],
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

          _sectionLabel('Privacy'),
          const SizedBox(height: 10),
          _groupedCard([
            _switchRow(
              icon: Icons.visibility_outlined,
              label: 'Share vitals with admin',
              value: _settings.shareDataWithAdmin,
              onChanged: (v) => _updateSettings(
                SettingsData(
                  themeMode: _settings.themeMode,
                  shareDataWithAdmin: v,
                  requireLoginOnOpen: _settings.requireLoginOnOpen,
                ),
              ),
            ),
            _divider(),
            _switchRow(
              icon: Icons.lock_clock_outlined,
              label: 'Require login on app open',
              value: _settings.requireLoginOnOpen,
              onChanged: (v) => _updateSettings(
                SettingsData(
                  themeMode: _settings.themeMode,
                  shareDataWithAdmin: _settings.shareDataWithAdmin,
                  requireLoginOnOpen: v,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 20),

          _sectionLabel('Account'),
          const SizedBox(height: 10),
          _groupedCard([
            _navRow(Icons.lock_outline_rounded, 'Change Password', AppColors.violet, _showChangePasswordDialog),
            _divider(),
            _navRow(Icons.logout_rounded, 'Log out', AppColors.violet, _confirmLogout),
            _divider(),
            _navRow(Icons.delete_outline_rounded, 'Delete Account', Colors.redAccent, _confirmDeleteAccount),
          ]),
        ],
      ),
    );
  }

  /// Small gray caption sitting above a grouped card — matches the
  /// reference's "ACCOUNT" / "PREFERENCES" style section labels,
  /// instead of the old bold title living inside the card itself.
  Widget _sectionLabel(String text, {Widget? trailing}) {
    return Row(
      children: [
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.slate, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        if (trailing != null) ...[const Spacer(), trailing],
      ],
    );
  }

  /// Plain white rounded card holding a set of rows — no header inside,
  /// since the section label now lives above it.
  Widget _groupedCard(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _divider() => Divider(height: 1, color: AppColors.violetMist.withValues(alpha: 0.6));

  /// Navigation-style row: icon circle, label, trailing chevron — the
  /// reference's core repeated pattern for tappable settings rows.
  Widget _navRow(IconData icon, String label, Color color, VoidCallback onTap) {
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
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color == Colors.redAccent ? Colors.redAccent : AppColors.midnight, fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios_rounded, color: AppColors.slateLight, size: 14),
          ],
        ),
      ),
    );
  }

  /// Same row shape as _navRow, but with a Switch instead of a chevron
  /// — used for the two boolean Privacy settings.
  Widget _switchRow({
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
            decoration: BoxDecoration(color: AppColors.violetSoft, shape: BoxShape.circle),
            child: Icon(icon, color: AppColors.violet, size: 17),
          ),
          const SizedBox(width: 14),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.midnight, fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
          ),
          const Spacer(),
          Switch(value: value, onChanged: onChanged, activeThumbColor: AppColors.violet),
        ],
      ),
    );
  }

  Widget _infoField(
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
        style: TextStyle(color: AppColors.midnight, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: AppColors.slate, fontSize: 12.5),
          filled: true,
          fillColor: enabled ? const Color(0xFFFBFAFF) : const Color(0xFFF7F6FF),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.violetMist)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.violet, width: 1.5)),
          disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.violetMist)),
          isDense: true,
        ),
      ),
    );
  }
}