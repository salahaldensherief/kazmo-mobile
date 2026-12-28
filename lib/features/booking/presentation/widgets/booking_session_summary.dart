import 'package:kazmo/art_core/widgets/text/price_widget.dart';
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
          previous.priceQuote != current.priceQuote ||
          previous.startTime != current.startTime ||
          previous.durationMinutes != current.durationMinutes ||
          previous.playMode != current.playMode ||
          previous.roomPlayModes != current.roomPlayModes ||
          previous.extraControllersCount != current.extraControllersCount,
      builder: (context, state) {
        final startTime = state.startTime;
        final breakdown =
            params.rooms.length > 1 && state.roomActivityIds.isEmpty
            ? (state.getCalculatedSubtotals(params, isArabic)['roomsBreakdown']
                      as List)
                  .whereType<Map<String, dynamic>>()
            : const <Map<String, dynamic>>[];
        final duration = state.getFormattedDuration(isArabic);
        String modeLabel(PlayMode value) => value == PlayMode.single
            ? AppStrings.singlePlay.tr()
            : AppStrings.multiPlay.tr();
        final roomsWithPlayMode = params.rooms
            .where((room) => room.hasDistinctPlayModeRates)
            .toList(growable: false);
        final mode = roomsWithPlayMode.isEmpty
            ? ''
            : roomsWithPlayMode.length == 1 && params.rooms.length == 1
            ? modeLabel(state.playMode)
            : roomsWithPlayMode
                  .map(
                    (room) =>
                        '${room.getDisplayTitle(isArabic)} · ${modeLabel(state.modeFor(room.id))}',
                  )
                  .join(' / ');
        final controllers = state.extraControllersCount > 0
            ? AppStrings.bookingExtraControllersCount.tr(
                args: [state.extraControllersCount.toString()],
              )
            : '';
        final extrasCount = params.extras.fold<int>(
          0,
          (sum, item) => sum + ((item['quantity'] as num?)?.toInt() ?? 1),
        );
        final extrasTotal = params.extras.fold<double>(
          0,
          (sum, item) =>
              sum +
              ((item['price'] as num?)?.toDouble() ?? 0) *
                  ((item['quantity'] as num?)?.toInt() ?? 1),
        );
        final formattedExtrasTotal = extrasTotal == extrasTotal.roundToDouble()
            ? extrasTotal.toInt().toString()
            : extrasTotal.toStringAsFixed(2);
        final extrasSummary = extrasCount > 0 && extrasTotal > 0
            ? AppStrings.inlineExtrasFooterSummary.tr(
                namedArgs: {
                  'amount': formattedExtrasTotal,
                  'currency': AppStrings.egpSymbol.tr(),
                  'count': '$extrasCount',
                },
              )
            : '';
        final detailParts = <String>[
          if (mode.isNotEmpty && breakdown.isEmpty) mode,
          if (controllers.isNotEmpty) controllers,
          if (extrasSummary.isNotEmpty) extrasSummary,
        ];

        return PlaySpotSurfaceCard(
          tone: PlaySpotCardTone.subtle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in breakdown)
                Row(
                  children: [
                    Expanded(
                      child: AppText(
                        text: [
                          item['roomName'],
                          modeLabel(
                            item['playMode'] == 'multi'
                                ? PlayMode.multi
                                : PlayMode.single,
                          ),
                        ].join(' · '),
                        variant: AppTextVariant.caption,
                      ),
                    ),
                    PriceWidget(
                      price: (item['discountedSubtotal'] as num).toDouble(),
                    ),
                  ],
                ),
              AppText(
                text: AppStrings.sessionSummary.tr(),
                variant: AppTextVariant.caption,
                color: tokens.ink2,
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              Row(
                children: [
                  Expanded(
                    child: AppText(
                      text: '$roomName · $duration',
                      variant: AppTextVariant.bodyStrong,
                      color: tokens.ink,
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
              if (startTime == null || detailParts.isNotEmpty) ...[
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: startTime == null
                      ? AppStrings.chooseSlotHint.tr()
                      : detailParts.join(' · '),
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
