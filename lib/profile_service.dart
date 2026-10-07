import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'theme/palette.dart';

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
  /// One of the caregiver-side colourway ids: 'teal' | 'graphite' | 'indigo' |
  /// 'rose' (see AppPalettes in theme/palette.dart). Ids from
  /// older builds ('mediwrist', 'sky', 'blue', 'violet', 'ruby', 'haiti') map to the
  /// default, and anything else (e.g. 'ocean'/'light'/'system') falls back
  /// to it via AppPalettes.resolve, so no migration is needed. The default
  /// below is read from AppPalettes rather than spelled out, so a new
  /// account can never be written with an id that has since been retired.
  String themeMode;

  /// Light/dark appearance, independent of [themeMode]: 'system' | 'light'
  /// | 'dark'. Absent for accounts created before dark mode existed, which
  /// AppBrightnessMode.fromId reads as 'system'.
  String brightnessMode;

  bool shareDataWithAdmin;
  bool requireLoginOnOpen;

  SettingsData({
    this.themeMode = AppPalettes.defaultHueId,
    this.brightnessMode = 'system',
    this.shareDataWithAdmin = true,
    this.requireLoginOnOpen = false,
  });

  factory SettingsData.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return SettingsData();
    return SettingsData(
      themeMode: map['themeMode'] ?? AppPalettes.defaultHueId,
      brightnessMode: map['brightnessMode'] ?? 'system',
      shareDataWithAdmin: map['shareDataWithAdmin'] ?? true,
      requireLoginOnOpen: map['requireLoginOnOpen'] ?? false,
    );
  }

  /// Returns a copy with the given fields replaced — lets the Profile
  /// screen change one setting without restating the other three, which
  /// previously made it easy to silently reset a value by omission.
  SettingsData copyWith({
    String? themeMode,
    String? brightnessMode,
    bool? shareDataWithAdmin,
    bool? requireLoginOnOpen,
  }) {
    return SettingsData(
      themeMode: themeMode ?? this.themeMode,
      brightnessMode: brightnessMode ?? this.brightnessMode,
      shareDataWithAdmin: shareDataWithAdmin ?? this.shareDataWithAdmin,
      requireLoginOnOpen: requireLoginOnOpen ?? this.requireLoginOnOpen,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'themeMode': themeMode,
      'brightnessMode': brightnessMode,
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

  /// The patient's photo lives beside the profile, not in it, so reading
  /// the profile (which the fall flow does) never downloads the picture.
  /// It's a small JPEG (ProfileScreen resizes it to 512px before saving),
  /// stored as base64 so it follows the account to any phone without
  /// Firebase Storage.
  DatabaseReference get _photoRef => _db.child('patients/$uid/profile_photo');

  Future<Uint8List?> fetchPhoto() async {
    final value = (await _photoRef.get()).value;
    if (value is! String || value.isEmpty) return null;
    try {
      return base64Decode(value);
    } on FormatException {
      return null;
    }
  }

  Future<void> savePhoto(Uint8List jpeg) async {
    await _photoRef.set(base64Encode(jpeg));
  }

  Future<void> removePhoto() async {
    await _photoRef.remove();
  }

  Future<void> saveProfile(ProfileData profile) async {
    await _profileRef.update(profile.toMap());
  }

  Future<void> saveSettings(SettingsData settings) async {
    await _settingsRef.update(settings.toMap());
  }

  /// Marks the signed-in account as registered in MediWrist. Google
  /// sign-in only lets in marked accounts (see sign_in_policy.dart), since
  /// Firebase can swap an unverified password for Google.
  Future<void> markRegistered() async {
    await _profileRef.child('registered').set(true);
  }

  Future<bool> isRegistered() async {
    final snapshot = await _profileRef.child('registered').get();
    return snapshot.value == true;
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