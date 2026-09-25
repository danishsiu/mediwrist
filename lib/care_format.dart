const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "9:14 PM": no seconds, which are noise to someone checking on a person,
/// and a non-breaking space so a narrow line never strands "PM".
String _clock(DateTime t) {
  final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$hour12:${t.minute.toString().padLeft(2, '0')} ${t.hour >= 12 ? 'PM' : 'AM'}';
}

int _daysBefore(DateTime t, DateTime now) =>
    DateTime(now.year, now.month, now.day).difference(DateTime(t.year, t.month, t.day)).inDays;

/// Formats an event time for a caregiver scanning a log: "Today, 10:32 AM",
/// "Yesterday, 9:14 PM", then "17 Sep, 9:14 PM".
String careEventTime(int ms, {DateTime? now}) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  final clock = _clock(t);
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
