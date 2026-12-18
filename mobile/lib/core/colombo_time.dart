// Layer:   Core
// Purpose: Date/time helpers that always use Colombo time (UTC+5:30).

import 'package:intl/intl.dart';

/// The bus runs on Colombo time (UTC+5:30, no daylight saving), whatever the phone's time zone.
class ColomboTime {
  ColomboTime._();

  static const _offset = Duration(hours: 5, minutes: 30);
  static const weekdayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  /// Current wall-clock time in Colombo, as a DateTime whose fields read as Colombo time.
  static DateTime now() {
    final utc = DateTime.now().toUtc().add(_offset);
    return DateTime(utc.year, utc.month, utc.day, utc.hour, utc.minute, utc.second);
  }

  static DateTime today() {
    final n = now();
    return DateTime(n.year, n.month, n.day);
  }

  static String dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  static DateTime parseDate(String yyyyMmDd) => DateFormat('yyyy-MM-dd').parseStrict(yyyyMmDd);

  static String weekdayKey(DateTime d) => weekdayKeys[d.weekday - 1];

  /// Combines a YYYY-MM-DD date and HH:mm time into one Colombo DateTime.
  static DateTime combine(String date, String time) {
    final d = parseDate(date);
    final parts = time.split(':');
    return DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
  }

  static String prettyDate(String yyyyMmDd) => DateFormat('EEE, d MMM yyyy').format(parseDate(yyyyMmDd));

  static String prettyTime(String hhmm) {
    final parts = hhmm.split(':');
    return DateFormat('h:mm a').format(DateTime(2000, 1, 1, int.parse(parts[0]), int.parse(parts[1])));
  }

  static String countdown(Duration d) {
    if (d.isNegative) return 'Departed';
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }
}

final lkr = NumberFormat.currency(locale: 'en_US', symbol: 'LKR ', decimalDigits: 0);
