List<DateTime> parseDates(String text, {required bool dmy, DateTime? now}) {
  final out = <DateTime>{};
  var t = text.toUpperCase();
  int year(String s) => s.length == 2 ? 2000 + int.parse(s) : int.parse(s);
  void monthEnd(int m, int y) => out.add(DateTime(y, m + 1, 0, 23, 59).subtract(const Duration(days: 2)));

  t = t.replaceAllMapped(RegExp(r'\b(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4}|\d{2})\b'), (x) {
    final a = int.parse(x[1]!), b = int.parse(x[2]!), y = year(x[3]!);
    var d = dmy ? a : b, m = dmy ? b : a;
    if (m > 12) (d, m) = (m, d);
    final date = DateTime(y, m, d, 23, 59);
    if (date.month == m && date.day == d) out.add(date);
    return ' ';
  });
  for (final x in RegExp(r'(?<![\d/.\-])(0?[1-9]|1[0-2])[/\-](20\d\d)\b').allMatches(t)) {
    monthEnd(int.parse(x[1]!), int.parse(x[2]!));
  }
  const months = ['JAN','FEB','MAR','APR','MAY','JUN','JUL','AUG','SEP','OCT','NOV','DEC'];
  for (final x in RegExp('\\b(${months.join('|')})[A-Z]*[ .\\-/]*(20\\d\\d|\\d\\d)\\b').allMatches(t)) {
    monthEnd(months.indexOf(x[1]!) + 1, year(x[2]!));
  }
  return out.where((d) => d.isAfter(now ?? DateTime.now())).toList()..sort((a, b) => b.compareTo(a));
}
