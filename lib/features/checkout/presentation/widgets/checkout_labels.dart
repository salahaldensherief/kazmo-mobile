import 'package:easy_localization/easy_localization.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/features/booking/data/models/booking_params.dart';

/// Locale-aware labels shared by the checkout summary and the booking status
/// reviews. Values come from the params handed over by the booking screen.
abstract final class CheckoutLabels {
  static String roomLine(CheckoutParams params, bool isArabic) {
    if (params.rooms.length > 1) {
      final names = params.rooms
          .map((room) => room.getName(isArabic))
          .join(', ');
      return '${AppStrings.bookRoomsCount.tr(args: ['${params.rooms.length}'])}: '
          '$names';
    }
    return '${params.room.spaceTypeLabel(isArabic)} \u00b7 '
        '${params.room.getName(isArabic)} \u00b7 '
        '${params.room.controllersCount} ${AppStrings.controllers.tr()} \u00b7 '
        '${params.room.screenSize} ${AppStrings.screen.tr()}';
  }

  static String durationLabel(CheckoutParams params) {
    final totalMinutes = params.duration;
    if (totalMinutes < 60) {
      return '$totalMinutes ${AppStrings.minutesShort.tr()}';
    }
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    final hoursLabel = hours == 1
        ? AppStrings.hour.tr(args: ['1'])
        : AppStrings.hourPlural.tr(args: ['$hours']);
    if (minutes == 0) return hoursLabel;
    return AppStrings.durationHoursMinutes.tr(args: ['$hours', '$minutes']);
  }
}
