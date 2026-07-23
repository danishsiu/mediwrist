import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

/// Basic patient info shown/edited on the Profile screen.
class ProfileData {
  String name;
  int age;
  String contactNumber;
  String emergencyContactName;
  String emergencyContactNumber;

  ProfileData({
    this.name = '',
    this.age = 0,
    this.contactNumber = '',
    this.emergencyContactName = '',
    this.emergencyContactNumber = '',
  });

  factory ProfileData.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return ProfileData();
    return ProfileData(
      name: map['name'] ?? '',
      age: map['age'] is int ? map['age'] : int.tryParse('${map['age']}') ?? 0,
      contactNumber: map['contactNumber'] ?? '',
      emergencyContactName: map['emergencyContactName'] ?? '',
      emergencyContactNumber: map['emergencyContactNumber'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'age': age,
      'contactNumber': contactNumber,
      'emergencyContactName': emergencyContactName,
      'emergencyContactNumber': emergencyContactNumber,
      'updatedAt': ServerValue.timestamp,
    };
  }
}

/// Appearance + privacy preferences, synced so they persist across devices.
class SettingsData {
  String themeMode; // 'light' | 'dark' | 'system'
  bool shareDataWithAdmin;
  bool requireLoginOnOpen;

  SettingsData({
    this.themeMode = 'system',
    this.shareDataWithAdmin = true,
    this.requireLoginOnOpen = false,
  });

  factory SettingsData.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return SettingsData();
    return SettingsData(
      themeMode: map['themeMode'] ?? 'system',
      shareDataWithAdmin: map['shareDataWithAdmin'] ?? true,
      requireLoginOnOpen: map['requireLoginOnOpen'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'themeMode': themeMode,
      'shareDataWithAdmin': shareDataWithAdmin,
      'requireLoginOnOpen': requireLoginOnOpen,
    };
  }
}

class ProfileService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app',
  ).ref();

  String? get uid => _auth.currentUser?.uid;
  String? get email => _auth.currentUser?.email;

  DatabaseReference get _profileRef => _db.child('patients/$uid/profile');
  DatabaseReference get _settingsRef => _db.child('patients/$uid/settings');

  Future<ProfileData> fetchProfile() async {
    final snapshot = await _profileRef.get();
    return ProfileData.fromMap(snapshot.value as Map<dynamic, dynamic>?);
  }

  Future<SettingsData> fetchSettings() async {
    final snapshot = await _settingsRef.get();
    return SettingsData.fromMap(snapshot.value as Map<dynamic, dynamic>?);
  }

  Future<void> saveProfile(ProfileData profile) async {
    await _profileRef.update(profile.toMap());
  }

  Future<void> saveSettings(SettingsData settings) async {
    await _settingsRef.update(settings.toMap());
  }

  /// Re-authenticates with the current password before changing it,
  /// since Firebase requires a recent login for sensitive account actions.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw Exception('No authenticated user found.');
    }
    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }

  Future<void> deleteAccount(String currentPassword) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw Exception('No authenticated user found.');
    }
    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(cred);
    await _db.child('patients/$uid').remove();
    await user.delete();
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}