import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Locale-aware date and time labels for the booking flow.
///
/// Dates keep their localized weekday/month names while day numbers always use
/// Western digits. Times keep Western digits and use the localized period
/// label (`AM`/`PM` in English, `ص`/`م` in Arabic).
abstract final class BookingDateTimeFormat {
  static const String _rangeSeparator = '\u2013';

  static String _localeCode(BuildContext context) =>
      Localizations.maybeLocaleOf(context)?.languageCode == 'ar' ? 'ar' : 'en';

  /// `Wed 9 Dec` in English, `الأربعاء 9 ديسمبر` in Arabic.
  static String dayMonth(BuildContext context, DateTime date) {
    final locale = _localeCode(context);
    final weekday = DateFormat('EEE', locale).format(date);
    final day = DateFormat('d', 'en').format(date);
    final month = DateFormat('MMM', locale).format(date);
    return '$weekday $day $month';
  }

  /// `6:00 PM` in English, `6:00 م` in Arabic.
  static String timeOfDay(BuildContext context, TimeOfDay time) {
    final isArabic = _localeCode(context) == 'ar';
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am
        ? (isArabic ? 'ص' : 'AM')
        : (isArabic ? 'م' : 'PM');
    return '$hour:$minute $period';
  }

  /// Start and end time for a session of [durationMinutes].
  static String range(
    BuildContext context,
    TimeOfDay start,
    int durationMinutes,
  ) {
    final startAt = DateTime(2000, 1, 1, start.hour, start.minute);
    final end = TimeOfDay.fromDateTime(
      startAt.add(Duration(minutes: durationMinutes)),
    );
    return '${timeOfDay(context, start)} '
        '$_rangeSeparator ${timeOfDay(context, end)}';
  }
}
