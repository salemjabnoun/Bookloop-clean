/// Small date helpers (no intl dependency).
const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October',
  'November', 'December'];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String monthName(DateTime d) => _months[d.month - 1];
String monthShort(DateTime d) => _months[d.month - 1].substring(0, 3);
String weekday(DateTime d) => _days[d.weekday - 1];
String weekdayShort(DateTime d) => _days[d.weekday - 1].substring(0, 3);

/// "7 Dec"
String dayMonth(DateTime d) => '${d.day} ${monthShort(d)}';

/// "Wednesday 2 December"
String longDate(DateTime d) => '${weekday(d)} ${d.day} ${monthName(d)}';

/// "2026-12-07" in local time.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whole calendar days from today to [d] (negative when in the past).
int daysFrom(DateTime d, {DateTime? now}) =>
    dateOnly(d).difference(dateOnly(now ?? DateTime.now())).inDays;

/// "just now", "5 min ago", "today", "1d ago", "3 Nov".
String ago(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = n.difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (daysFrom(d, now: n) == 0) return 'today';
  final days = -daysFrom(d, now: n);
  if (days < 7) return '${days}d ago';
  return dayMonth(d);
}

String weeksLabel(int days) {
  final w = (days / 7).round();
  return w == 1 ? '1 week' : '$w weeks';
}
