// Display only. The seller's manual close switch overrides the timetable.
bool openAt(bool? active, Map? weekly, {DateTime? now}) {
  if (active != true) return false;
  if (weekly == null || weekly.isEmpty) return true;
  const days = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];
  final ist = (now ?? DateTime.now()).toUtc().add(
    const Duration(hours: 5, minutes: 30),
  );
  final minute = ist.hour * 60 + ist.minute;
  int? parse(dynamic value) {
    final m = RegExp(
      r'^(\d{1,2}):(\d\d)\s*(AM|PM)?$',
    ).firstMatch(value.toString().trim().toUpperCase());
    if (m == null) return null;
    int h = int.parse(m[1]!), n = int.parse(m[2]!);
    if (h > 23 || n > 59) return null;
    if (m[3] != null) {
      if (h < 1 || h > 12) return null;
      h = h % 12 + (m[3] == 'PM' ? 12 : 0);
    }
    return h * 60 + n;
  }

  bool? within(dynamic d, bool previous) {
    if (d is! Map) return null;
    if (d['isClosed'] == true) return false;
    final a = parse(d['openTime']), b = parse(d['closeTime']);
    if (a == null || b == null) return null;
    if (previous) return b < a && minute < b;
    return a == b || (minute >= a && (b < a || minute < b));
  }

  return (within(weekly[days[(ist.weekday + 5) % 7]], true) ?? false) ||
      (within(weekly[days[ist.weekday - 1]], false) ?? true);
}
