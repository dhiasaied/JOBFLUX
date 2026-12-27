const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whole calendar days from [a] to [b]. Uses UTC so clock changes don't matter.
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n, d.hour, d.minute);

String clock(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';
String weekday(DateTime d) => _days[d.weekday - 1];
String longDate(DateTime d) => '${weekday(d)} ${shortDate(d)}';

/// "Today", "Tomorrow", "3 days ago"...
String relativeDay(DateTime d, DateTime now) {
  final n = daysBetween(now, d);
  return switch (n) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    > 1 && < 7 => longDate(d),
    < -1 && > -7 => '${-n} days ago',
    _ => shortDate(d),
  };
}

String count(int n, String one, [String? many]) => '$n ${n == 1 ? one : many ?? '${one}s'}';
String percent(num part, num whole) => whole == 0 ? '–' : '${(part / whole * 100).round()}%';
String salary(int? min, int? max) => min == null || min == 0
    ? 'Salary not given'
    : max == null || max == min
        ? '€${min}k'
        : '€${min}k–${max}k';
String timer(int seconds) => '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
String initials(String name) {
  final p = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
  if (p.isEmpty) return '?';
  return (p.first[0] + (p.length > 1 ? p.last[0] : '')).toUpperCase();
}
