import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/services/shop_hours.dart';

void main() {
  final schedule = {
    'monday': {'openTime': '10:00 PM', 'closeTime': '01:00 AM'},
    'tuesday': {'isClosed': true},
  };
  test('Monday overnight hours in India', () {
    expect(openAt(true, schedule, now: DateTime.utc(2026, 12, 14, 19)), isTrue);
    expect(
      openAt(true, schedule, now: DateTime.utc(2026, 12, 14, 20)),
      isFalse,
    );
    expect(
      openAt(false, schedule, now: DateTime.utc(2026, 12, 14, 19)),
      isFalse,
    );
  });
  test('No schedule preserves seller switch', () {
    expect(openAt(true, {}), isTrue);
    expect(openAt(false, null), isFalse);
  });
}
