class RelativeTimeResult {
  final int years;
  final int months;
  final int days;
  final TimeDirection direction;

  const RelativeTimeResult({
    required this.years,
    required this.months,
    required this.days,
    required this.direction,
  });

  bool get isZero => years == 0 && months == 0 && days == 0;
}

enum TimeDirection { past, future, same }

class DateMath {
  static const int minYear = 1900;
  static const int maxYear = 2100;

  static DateTime stripTime(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static int daysInMonth(int year, int month) {
    final DateTime lastDay = DateTime(year, month + 1, 0);
    return lastDay.day;
  }

  static DateTime normalizeDate(int year, int month, int day) {
    int newYear = year;
    int newMonth = month;
    while (newMonth < 1) {
      newYear -= 1;
      newMonth += 12;
    }
    while (newMonth > 12) {
      newYear += 1;
      newMonth -= 12;
    }
    if (newYear > maxYear) {
      return DateTime(maxYear, 12, 31);
    }
    if (newYear < minYear) {
      return DateTime(minYear, 1, 1);
    }

    final DateTime clamped = _clampDayForward(newYear, newMonth, day);
    return stripTime(clamped);
  }

  static DateTime _clampDayForward(int year, int month, int day) {
    final int daysInTarget = daysInMonth(year, month);
    if (day <= daysInTarget) {
      return DateTime(year, month, day);
    }
    return DateTime(year, month, daysInTarget);
  }

  static DateTime addYearsClamped(DateTime date, int years) {
    final int targetYear = date.year + years;
    return _clampDayForward(targetYear, date.month, date.day);
  }

  static DateTime addMonthsClamped(DateTime date, int months) {
    final int totalMonths = date.month + months - 1;
    final int targetYear = date.year + (totalMonths ~/ 12);
    final int targetMonth = (totalMonths % 12) + 1;
    return _clampDayForward(targetYear, targetMonth, date.day);
  }

  static RelativeTimeResult calculateRelative(
      DateTime reference, DateTime eventDate) {
    final DateTime ref = stripTime(reference);
    final DateTime target = stripTime(eventDate);

    if (ref.isAtSameMomentAs(target)) {
      return const RelativeTimeResult(
          years: 0, months: 0, days: 0, direction: TimeDirection.same);
    }

    final bool future = target.isAfter(ref);
    final DateTime start = future ? ref : target;
    final DateTime end = future ? target : ref;

    DateTime cursor = start;
    int years = 0;
    while (true) {
      final DateTime candidate = addYearsClamped(cursor, 1);
      if (candidate.isAfter(end)) break;
      years += 1;
      cursor = candidate;
    }

    int months = 0;
    while (true) {
      final DateTime candidate = addMonthsClamped(cursor, 1);
      if (candidate.isAfter(end)) break;
      months += 1;
      cursor = candidate;
    }

    final int days = end.difference(cursor).inDays;

    final TimeDirection direction =
        future ? TimeDirection.future : TimeDirection.past;
    if (years == 0 && months == 0 && days == 0) {
      return const RelativeTimeResult(
          years: 0, months: 0, days: 0, direction: TimeDirection.same);
    }
    return RelativeTimeResult(
        years: years, months: months, days: days, direction: direction);
  }

  static String formatRelative(RelativeTimeResult relative) {
    final String yearsPart = relative.years > 0 ? '${relative.years}Y ' : '';
    final String monthsPart = '${relative.months}M ';
    final String daysPart = '${relative.days}D';
    return (yearsPart + monthsPart + daysPart).trim();
  }

  static String friendlyDate(DateTime date) {
    const List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final String day = date.day.toString().padLeft(2, '0');
    final String month = months[date.month - 1];
    return '$day $month ${date.year}';
  }
}
