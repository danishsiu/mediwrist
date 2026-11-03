import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/vitals_service.dart';

void main() {
  test('the caregiver\'s own ranges win field by field over the admin\'s', () {
    final t = VitalThresholds.fromMaps(
      {'minHeartRate': 55, 'maxHeartRate': 110, 'minSpo2': 94},
      {'maxHeartRate': 130},
    );
    expect(t, VitalThresholds(minHeartRate: 55, maxHeartRate: 130, minSpo2: 94));
  });

  test('with no ranges set anywhere, the standard ones apply', () {
    expect(VitalThresholds.fromMaps(null, null), VitalThresholds());
  });

  test('a range survives a round trip through its map', () {
    final t = VitalThresholds(minHeartRate: 45, maxHeartRate: 140, minSpo2: 90);
    expect(VitalThresholds.fromMaps(null, t.toMap()), t);
  });
}
