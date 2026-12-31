import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_date_section.dart';
import '../booking_cubit.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

import 'booking_date_time_format.dart';

/// Schedule heading and the localized selected-date pill.
class BookingHeader extends StatelessWidget {
  final DateTime selectedDate;

  const BookingHeader({super.key, required this.selectedDate});

  static Future<void> pickDay(BuildContext context) async {
    final cubit = context.read<BookingCubit>();
    final first = DateUtils.dateOnly(DateTime.now());
    final last = DateUtils.addDaysToDate(first, LoungeDateSection.dayCount - 1);
    final current = DateUtils.dateOnly(cubit.state.selectedDate);
    final date = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate: current.isBefore(first) || current.isAfter(last)
          ? first
          : current,
    );
    if (context.mounted && date != null && !cubit.isClosed) {
      cubit.selectDate(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final heading = AppText(
      text: AppStrings.bookingSchedule.tr(),
      variant: AppTextVariant.heading,
      fontWeight: FontWeight.w700,
      color: tokens.ink,
    );
    final datePill = Semantics(
      button: true,
      label: AppStrings.changeBookingDay.tr(),
      child: InkWell(
        onTap: () => pickDay(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppComponentTokens.buttonHeight,
          ),
          child: Align(
            widthFactor: 1,
            child: PlaySpotStatusPill(
              label: BookingDateTimeFormat.dayMonth(context, selectedDate),
              tone: PlaySpotStatusTone.accent,
              icon: Icons.calendar_today_rounded,
            ),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              const SizedBox(height: AppSpacingTokens.s8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: datePill,
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: heading),
            const SizedBox(width: AppSpacingTokens.s8),
            datePill,
          ],
        );
      },
    );
  }
}
