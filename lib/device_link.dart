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

/// The setup network's password; empty while it's an open network (owner's
/// choice, 2026-11-29). Keep in step with SETUP_AP_PASSWORD in
/// hardware/firmware/mediwrist_band/config.h.
const String kWristbandSetupPassword = '';

/// Where a request to open the wristband's setup network stands.
enum WristbandSetup {
  /// Nothing asked, or it's over: the band is back, or it has been too long.
  idle,

  /// Asked; the band checks every 20 s, so give it a minute.
  asked,

  /// Asked over a minute ago and the band never said it opened.
  unanswered,

  /// The band said it opened its setup network and hasn't been back since.
  open,
}

/// The band writes `setupOpenedAt` just before going offline and `lastSync`
/// again once it's back, so whichever is newer says which side of the setup
/// it's on. Times are the database's clock, `now` the phone's.
WristbandSetup wristbandSetup(DeviceHealth device, DateTime now) {
  final ms = now.millisecondsSinceEpoch;
  final requested = device.setupRequestedAt;
  final opened = device.setupOpenedAt;
  // It closes after 5 minutes nobody uses it; a page in use keeps it open longer.
  if (opened != null && (device.lastSync == null || opened > device.lastSync!) && ms - opened < 15 * 60000) {
    return WristbandSetup.open;
  }
  if (requested == null || (opened != null && opened >= requested)) return WristbandSetup.idle;
  final age = ms - requested;
  if (age < 60000) return WristbandSetup.asked;
  if (age < 10 * 60000) return WristbandSetup.unanswered;
  return WristbandSetup.idle;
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
