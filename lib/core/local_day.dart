DateTime localDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

String dayKey(DateTime day) {
  final month = day.month.toString().padLeft(2, '0');
  final date = day.day.toString().padLeft(2, '0');
  return '${day.year.toString().padLeft(4, '0')}-$month-$date';
}

bool inPeriod(DateTime day, DateTime start, DateTime end) =>
    !day.isBefore(start) && day.isBefore(end);
