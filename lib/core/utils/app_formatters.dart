import 'package:intl/intl.dart';

final class AppFormatters {
  const AppFormatters._();

  static DateFormat? _cardDate;
  static DateFormat? _weekday;
  static DateFormat? _weekdayFull;
  static DateFormat? _hour;
  static DateFormat? _dayOfMonth;
  static DateFormat? _dayMonthFull;
  static DateFormat? _shortMonth;
  static DateFormat? _monthYearFull;
  static NumberFormat? _decimal;

  static String formatCardDate(DateTime date) {
    _cardDate ??= DateFormat('d MMM yyyy', 'id_ID');
    return _cardDate!.format(date.toLocal());
  }

  static String formatDecimal(int value) {
    _decimal ??= NumberFormat.decimalPattern('id_ID');
    return _decimal!.format(value);
  }

  static String formatWeekdayInitial(DateTime day) {
    _weekday ??= DateFormat('E', 'id_ID');
    return _weekday!.format(day).substring(0, 1).toUpperCase();
  }

  static String formatWeekdayFull(DateTime day) {
    _weekdayFull ??= DateFormat('EEEE, d MMM', 'id_ID');
    return _weekdayFull!.format(day);
  }

  static String formatHour(DateTime time) {
    _hour ??= DateFormat('HH');
    return _hour!.format(time);
  }

  static String formatDayOfMonth(DateTime day) {
    _dayOfMonth ??= DateFormat('d');
    return _dayOfMonth!.format(day);
  }

  static String formatDayMonthFull(DateTime day) {
    _dayMonthFull ??= DateFormat('d MMMM', 'id_ID');
    return _dayMonthFull!.format(day);
  }

  static String formatShortMonth(DateTime monthDate) {
    _shortMonth ??= DateFormat('MMM', 'id_ID');
    return _shortMonth!.format(monthDate);
  }

  static String formatMonthYearFull(DateTime monthDate) {
    _monthYearFull ??= DateFormat('MMMM yyyy', 'id_ID');
    return _monthYearFull!.format(monthDate);
  }
}
