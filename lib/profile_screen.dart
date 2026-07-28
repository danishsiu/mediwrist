import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'profile_service.dart';
import 'background_service.dart';

// MediWrist palette, matching home_screen.dart / auth_screen.dart
const _kAccent = Color(0xFF8A3FFC);
const _kAccentBg = Color(0xFFF0EDFF);
const _kDarkText = Color(0xFF1E1B4B);
const _kMutedText = Color(0xFF6E6A9A);
const _kBorder = Color(0xFFC6BFFF);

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

  String? _loadError;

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

  Future<void> _savePersonalInfo() async {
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
        backgroundColor: isError ? Colors.redAccent : _kAccent,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Change Password', style: TextStyle(color: _kDarkText)),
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
            style: ElevatedButton.styleFrom(backgroundColor: _kAccent),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Log out?', style: TextStyle(color: _kDarkText)),
        content: const Text('You will need to sign in again to view your vitals.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _kAccent),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete account', style: TextStyle(color: _kDarkText)),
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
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
      return const Center(child: CircularProgressIndicator(color: _kAccent));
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
              const Text('Could not load your profile',
                  style: TextStyle(color: _kDarkText, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text(_loadError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _kMutedText, fontSize: 12)),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _kAccent),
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
      padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Profile',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _kDarkText),
          ),
          const SizedBox(height: 4),
          const Text(
            'Manage the patient\'s information and your app preferences',
            style: TextStyle(color: _kMutedText, fontSize: 14),
          ),
          const SizedBox(height: 28),

          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: _kAccentBg,
                  child: Text(
                    initials,
                    style: const TextStyle(fontSize: 28, color: _kAccent, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _nameController.text.isEmpty ? 'Unnamed Patient' : _nameController.text,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kDarkText),
                ),
                const SizedBox(height: 2),
                Text(
                  'Caregiver account: ${_service.email ?? ''}',
                  style: const TextStyle(color: _kMutedText, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          _sectionCard(
            title: 'Patient Information',
            trailing: IconButton(
              icon: Icon(_editingInfo ? Icons.close : Icons.edit_outlined, color: _kAccent),
              onPressed: () => setState(() => _editingInfo = !_editingInfo),
            ),
            children: [
              _infoField('Patient Name', _nameController, enabled: _editingInfo),
              _infoField('Patient Age', _ageController, enabled: _editingInfo,
                  keyboardType: TextInputType.number),
              _infoField('Patient Contact Number (used for auto-call)', _contactController, enabled: _editingInfo,
                  keyboardType: TextInputType.phone),
              _infoField('Secondary Contact Name', _emergencyNameController,
                  enabled: _editingInfo),
              _infoField('Secondary Contact Number', _emergencyContactController,
                  enabled: _editingInfo, keyboardType: TextInputType.phone),
              if (_editingInfo)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _saving ? null : _savePersonalInfo,
                      child: _saving
                          ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                          : const Text('Save Changes',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
            ],
          ),

          _sectionCard(
            title: 'Privacy',
            children: [
              SwitchListTile(
                activeColor: _kAccent,
                contentPadding: EdgeInsets.zero,
                title: const Text('Share vitals with admin dashboard',
                    style: TextStyle(color: _kDarkText, fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text('Required for care team monitoring',
                    style: TextStyle(color: _kMutedText, fontSize: 12)),
                value: _settings.shareDataWithAdmin,
                onChanged: (v) => _updateSettings(
                  SettingsData(
                    themeMode: _settings.themeMode,
                    shareDataWithAdmin: v,
                    requireLoginOnOpen: _settings.requireLoginOnOpen,
                  ),
                ),
              ),
              SwitchListTile(
                activeColor: _kAccent,
                contentPadding: EdgeInsets.zero,
                title: const Text('Require login every time app opens',
                    style: TextStyle(color: _kDarkText, fontSize: 14, fontWeight: FontWeight.w600)),
                value: _settings.requireLoginOnOpen,
                onChanged: (v) => _updateSettings(
                  SettingsData(
                    themeMode: _settings.themeMode,
                    shareDataWithAdmin: _settings.shareDataWithAdmin,
                    requireLoginOnOpen: v,
                  ),
                ),
              ),
            ],
          ),

          _sectionCard(
            title: 'Account',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.lock_outline_rounded, color: _kAccent),
                title: const Text('Change Password', style: TextStyle(color: _kDarkText, fontWeight: FontWeight.w600)),
                onTap: _showChangePasswordDialog,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.logout_rounded, color: _kAccent),
                title: const Text('Log out', style: TextStyle(color: _kDarkText, fontWeight: FontWeight.w600)),
                onTap: _confirmLogout,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                title: const Text('Delete Account',
                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
                onTap: _confirmDeleteAccount,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.01), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kDarkText)),
              if (trailing != null) trailing,
            ],
          ),
          const Divider(height: 24, color: Color(0xFFE8E5FF)),
          ...children,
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
        style: const TextStyle(color: _kDarkText),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _kMutedText, fontSize: 13),
          filled: true,
          fillColor: enabled ? const Color(0xFFFBFBFF) : const Color(0xFFF7F6FF),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _kBorder)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2DFFF))),
          disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2DFFF))),
          isDense: true,
        ),
      ),
    );
  }
}