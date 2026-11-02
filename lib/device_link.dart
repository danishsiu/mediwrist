import 'vitals_service.dart';

/// While the readings in the database were seeded by hand for the supervisor
/// demo, none of them was ever fresh, so this switch ignored a reading's age
/// and the band's connection flag and Vitals kept saying "Connected to
/// Device". The wristband firmware (hardware/firmware) now writes
/// `current_vitals` and `device_health`, so the checks below are on.
///
/// Set it back to true only to demo an account that has seeded data and no
/// band: with it false, that account shows "No recent readings".
const bool kSeededDemoData = false;

/// How long a reading counts as current. Past this, Vitals stops judging
/// the wearer on it and says when the last one arrived instead.
const Duration readingFreshFor = Duration(minutes: 10);

/// Whether the latest reading is too old to say anything about the wearer
/// now. A missing timestamp is not stale: the view already has its own
/// "No readings yet" state for that.
bool readingIsStale(int? lastUpdated, DateTime now, {bool seeded = kSeededDemoData}) {
  if (seeded || lastUpdated == null) return false;
  return now.difference(DateTime.fromMillisecondsSinceEpoch(lastUpdated)) > readingFreshFor;
}

/// What the Vitals footer says about the wristband's link to the phone.
enum DeviceLink {
  /// Readings are arriving: "Connected to Device".
  connected,

  /// The band reports itself disconnected.
  disconnected,

  /// Nothing has arrived for a while, or ever.
  silent,
}

/// One rule for the Vitals footer, so it can't disagree with Device. The
/// band's own flag counts only while something fresh backs it: a band that
/// is switched off leaves its last "connected" and signal in the database,
/// so a flag or reading older than [readingFreshFor] proves nothing.
DeviceLink deviceLink({
  required DeviceHealth device,
  required int? lastReading,
  required DateTime now,
  bool seeded = kSeededDemoData,
}) {
  if (seeded) return DeviceLink.connected;
  if (device.hasData && !device.connected) return DeviceLink.disconnected;
  final latest = [lastReading, device.lastSync].whereType<int>().fold<int?>(null, (a, b) => a == null || b > a ? b : a);
  if (latest == null || readingIsStale(latest, now, seeded: false)) return DeviceLink.silent;
  return DeviceLink.connected;
}
