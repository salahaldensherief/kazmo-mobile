import 'package:easy_localization/easy_localization.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';

/// Locale-aware labels shared by the checkout summary and the booking status
/// reviews. Values come from the params handed over by the booking screen.
abstract final class CheckoutLabels {
  static String roomLine(CheckoutParams params, bool isArabic) {
    if (params.rooms.length > 1) {
      return params.rooms
          .map((room) {
            final mode = params.roomsBreakdown
                .where((r) => r['roomId'] == room.id)
                .firstOrNull?['playMode'];
            final name = room.getDisplayTitle(isArabic);
            if (!room.hasDistinctPlayModeRates || mode == null) return name;
            return [
              name,
              (mode == 'multi' ? AppStrings.multiPlay : AppStrings.singlePlay)
                  .tr(),
            ].join(' · ');
          })
          .join('\n');
    }
    final room = params.room;
    final screen = room.screenSize.trim();
    return [
      room.getName(isArabic),
      if (room.controllersCount > 0)
        '${room.controllersCount} ${AppStrings.controllers.tr()}',
      if (screen.isNotEmpty && num.tryParse(screen) != 0)
        '$screen ${AppStrings.screen.tr()}',
    ].join(' · ');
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
