import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/utils/extensions/date_time_extensions.dart';
import 'package:playspot/art_core/widgets/cards/kazmo_meta_grid.dart';

import '../../data/models/booking_model.dart';

/// Three-column Date / Time / Setup summary strip built on [KazmoMetaGrid].
class BookingCardScheduleStrip extends StatelessWidget {
  final BookingModel booking;
  final bool isUpcoming;

  const BookingCardScheduleStrip({
    super.key,
    required this.booking,
    required this.isUpcoming,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context)?.languageCode == 'ar'
        ? 'ar'
        : 'en';
    final dateText = DateFormat('EEE, d MMM', locale).format(booking.date);
    final timeText = booking.startDateTime.toAppTimeString(locale: locale);
    final setupText = _setupLabel();

    return KazmoMetaGrid(
      items: [
        (AppStrings.bookingDate.tr(), dateText),
        (AppStrings.startTime.tr(), timeText),
        (AppStrings.selectedRooms.tr(), setupText),
      ],
    );
  }

  String _setupLabel() {
    final room = booking.roomName.trim();
    if (room.isNotEmpty) return room;
    final space = booking.spaceType?.trim() ?? '';
    if (space.isNotEmpty) return space;
    final playMode = booking.playMode;
    if (playMode != null) {
      return playMode == 'single'
          ? AppStrings.singlePlay.tr()
          : AppStrings.multiPlay.tr();
    }
    return '—';
  }
}
