import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:focusnflow/study/rooms.dart';

void main() {
  final now = DateTime.utc(2026, 12, 2, 12);
  Map<String, dynamic> room(Duration age, int count) => {
    'capacity': 4,
    'occupied': count,
    'reportedAt': Timestamp.fromDate(now.subtract(age)),
  };
  test('missing reports and malformed counts are unknown', () {
    expect(occupancyLabel({}, now), 'Occupancy unknown');
    expect(occupancyLabel(room(Duration.zero, 5), now), 'Occupancy unknown');
  });
  test('five-minute boundary is fresh; older and future reports are stale', () {
    expect(
      occupancyLabel(room(const Duration(minutes: 5), 1), now),
      contains('3 seats free'),
    );
    expect(
      occupancyLabel(room(const Duration(minutes: 5, seconds: 1), 1), now),
      contains('Availability not confirmed'),
    );
    expect(
      occupancyLabel(room(const Duration(seconds: -1), 1), now),
      contains('Availability not confirmed'),
    );
  });
  test('full and offline never look available', () {
    expect(occupancyLabel(room(Duration.zero, 4), now), startsWith('Full'));
    expect(
      occupancyLabel(room(Duration.zero, 0), now, cached: true),
      contains('unconfirmed'),
    );
  });
}
