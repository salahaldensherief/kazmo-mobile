import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';

import '../booking_cubit.dart';
import '../booking_state.dart';
import 'booking_date_time_format.dart';

/// Editable session summary shown under the slot grid.
class BookingSessionSummary extends StatelessWidget {
  final BookingDetailsParams params;

  const BookingSessionSummary({super.key, required this.params});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    final tokens = AppColorTokens.of(context);
    final roomName = params.room.getDisplayTitle(isArabic);

    return BlocBuilder<BookingCubit, BookingState>(
      buildWhen: (previous, current) =>
          previous.roomActivityIds != current.roomActivityIds ||
          previous.startTime != current.startTime ||
          previous.durationMinutes != current.durationMinutes ||
          previous.playMode != current.playMode ||
          previous.roomPlayModes != current.roomPlayModes ||
          previous.extraControllersCount != current.extraControllersCount,
      builder: (context, state) {
        final startTime = state.startTime;
        final duration = state.getFormattedDuration(isArabic);
        String modeLabel(PlayMode value) => value == PlayMode.single
            ? AppStrings.singlePlay.tr()
            : AppStrings.multiPlay.tr();
        final mode = params.rooms.length == 1
            ? modeLabel(state.playMode)
            : params.rooms
                  .map(
                    (room) =>
                        '${room.getDisplayTitle(isArabic)} · ${modeLabel(state.modeFor(room.id))}',
                  )
                  .join(' / ');
        final controllers = state.extraControllersCount > 0
            ? AppStrings.bookingExtraControllersCount.tr(
                args: [state.extraControllersCount.toString()],
              )
            : AppStrings.bookingNoExtraControllers.tr();

        return PlaySpotSurfaceCard(
          tone: PlaySpotCardTone.subtle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppText(
                      text: AppStrings.sessionSummary.tr(),
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                  AppText(
                    text: AppStrings.bookingEditable.tr(),
                    variant: AppTextVariant.caption,
                    fontWeight: FontWeight.w600,
                    color: tokens.accentText,
                    maxLines: 1,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              Row(
                children: [
                  Expanded(
                    child: AppText(
                      text: '$roomName · $duration',
                      variant: AppTextVariant.bodyStrong,
                      color: tokens.ink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (startTime != null) ...[
                    const SizedBox(width: AppSpacingTokens.s8),
                    AppText(
                      text: BookingDateTimeFormat.timeOfDay(context, startTime),
                      variant: AppTextVariant.bodyStrong,
                      color: tokens.ink,
                      textDirection: ui.TextDirection.ltr,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s4),
              AppText(
                text: startTime == null
                    ? AppStrings.chooseSlotHint.tr()
                    : '$mode · $controllers',
                variant: AppTextVariant.caption,
                color: tokens.ink2,
              ),
            ],
          ),
        );
      },
    );
  }
}
