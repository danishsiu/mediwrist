const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "9:14 PM": no seconds, which are noise to someone checking on a person,
/// and a non-breaking space so a narrow line never strands "PM".
String _clock(DateTime t, {bool seconds = false}) {
  final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final sec = seconds ? ':${t.second.toString().padLeft(2, '0')}' : '';
  return '$hour12:${t.minute.toString().padLeft(2, '0')}$sec ${t.hour >= 12 ? 'PM' : 'AM'}';
}

int _daysBefore(DateTime t, DateTime now) =>
    DateTime(now.year, now.month, now.day).difference(DateTime(t.year, t.month, t.day)).inDays;

/// Formats an event time for a caregiver scanning a log: "Today, 10:32 AM",
/// "Yesterday, 9:14 PM", then "17 Sep, 9:14 PM".
///
/// [seconds] is for the Device tab's sync time, where the band reports every
/// 15 s and only the seconds show that it still is.
String careEventTime(int ms, {DateTime? now, bool seconds = false}) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  final clock = _clock(t, seconds: seconds);
  return switch (_daysBefore(t, now ?? DateTime.now())) {
    0 => 'Today, $clock',
    1 => 'Yesterday, $clock',
    _ => '${t.day} ${_months[t.month - 1]}, $clock',
  };
}

/// When the latest reading arrived, to follow "Updated" under the status
/// headline: "9:36 AM" the same day, then "yesterday, 9:14 PM" and
/// "17 Sep, 9:14 PM", so an old reading never passes for a fresh one.
String careUpdatedTime(int ms, {DateTime? now}) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  final clock = _clock(t);
  return switch (_daysBefore(t, now ?? DateTime.now())) {
    0 => clock,
    1 => 'yesterday, $clock',
    _ => '${t.day} ${_months[t.month - 1]}, $clock',
  };
}
