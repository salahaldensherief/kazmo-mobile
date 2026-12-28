import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

import '../booking_cubit.dart';
import '../booking_state.dart';

/// Duration card. Every preset stays visible; unavailable ones render disabled
/// with an inline reason instead of disappearing.
class DurationSelector extends StatelessWidget {
  const DurationSelector({super.key});

  static const List<int> _presetMinutes = [60, 120, 180];

  @override
  Widget build(BuildContext context) {
    final bookingCubit = context.read<BookingCubit>();
    final isArabic = context.locale.languageCode == 'ar';
    final tokens = AppColorTokens.of(context);
    final hourSuffix = AppStrings.hoursShort.tr();

    return BlocBuilder<BookingCubit, BookingState>(
      buildWhen: (previous, current) =>
          previous.durationMinutes != current.durationMinutes ||
          previous.isOpenTime != current.isOpenTime ||
          previous.playMode != current.playMode ||
          previous.roomActivityIds != current.roomActivityIds ||
          previous.roomPlayModes != current.roomPlayModes ||
          previous.slotPrices != current.slotPrices ||
          previous.startTime != current.startTime ||
          previous.bookedTimeSlots != current.bookedTimeSlots ||
          previous.selectedDate != current.selectedDate,
      builder: (context, state) {
        final maxDuration = bookingCubit.getMaxAvailableDurationMinutes();
        final openRate = bookingCubit.effectiveOpenTimeHourlyRate;
        final openBookable = openRate != null && openRate > 0;
        final openSelected = openBookable && state.isOpenTime;
        final hasUnbookableFixed = _presetMinutes.any(
          (minutes) => minutes > maxDuration,
        );

        return PlaySpotSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacingTokens.s8,
                  runSpacing: AppSpacingTokens.s4,
                  children: [
                    AppText(
                      text: AppStrings.duration.tr(),
                      variant: AppTextVariant.bodyStrong,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                    AppText(
                      text: AppStrings.bookingMinimumHour.tr(),
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacingTokens.s8,
                runSpacing: AppSpacingTokens.s8,
                children: [
                  for (final minutes in _presetMinutes)
                    _DurationChip(
                      label: '${minutes ~/ 60}$hourSuffix',
                      bookable: minutes <= maxDuration,
                      selected:
                          !openSelected && state.durationMinutes == minutes,
                      onTap: () => bookingCubit.setDurationMinutes(minutes),
                    ),
                  _DurationChip(
                    label: AppStrings.openTimeDuration.tr(),
                    bookable: openBookable,
                    selected: openSelected,
                    onTap: bookingCubit.selectOpenTime,
                  ),
                ],
              ),
              if (!openBookable) ...[
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text:
                      (bookingCubit.supportsOpenTime
                              ? AppStrings.openTimeRateNotSet
                              : AppStrings.openTimeUnavailable)
                          .tr(),
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                ),
              ] else if (openSelected) ...[
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: AppStrings.openTimeRatePerHour.tr(
                    args: [
                      openRate == openRate.roundToDouble()
                          ? openRate.toStringAsFixed(0)
                          : openRate.toStringAsFixed(2),
                    ],
                  ),
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w700,
                  color: tokens.accentText,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: AppStrings.openTimePayAtCloseNote.tr(),
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                ),
              ],
              if (hasUnbookableFixed) ...[
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: _limitReason(state, isArabic, maxDuration),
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

  String _limitReason(BookingState state, bool isArabic, int maxDuration) {
    if (maxDuration <= 60) {
      return AppStrings.bookingDurationLimitOneHour.tr();
    }
    final hours = maxDuration ~/ 60;
    final mins = maxDuration % 60;
    final formatted = mins == 0
        ? '$hours ${AppStrings.hoursShort.tr()}'
        : '$hours${AppStrings.hoursShort.tr()} $mins${AppStrings.minutesShort.tr()}';
    return AppStrings.bookingDurationLimitHours.tr(
      args: [formatted, formatted],
    );
  }
}

class _DurationChip extends StatelessWidget {
  final String label;
  final bool bookable;
  final bool selected;
  final VoidCallback onTap;

  const _DurationChip({
    required this.label,
    required this.bookable,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (!bookable) {
      return PlaySpotFilterPill(
        label: label,
        variant: PlaySpotFilterPillVariant.disabled,
      );
    }
    return PlaySpotFilterPill(label: label, selected: selected, onTap: onTap);
  }
}
