import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/kazmo_date_strip.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/lounge_section_heading.dart';

/// `Select date` header plus the five-day KAZMO date strip.
class LoungeDateSection extends StatelessWidget {
  const LoungeDateSection({super.key});

  static const int dayCount = 5;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final locale = context.locale.toString();
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (previous, current) =>
          previous.selectedDate != current.selectedDate,
      builder: (context, state) {
        final today = DateUtils.dateOnly(DateTime.now());
        final selected = state.selectedDate ?? today;
        final dates = List<DateTime>.generate(
          dayCount,
          (index) => today.add(Duration(days: index)),
        );
        final monthLabel = DateFormat.yMMMM(locale).format(selected);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoungeSectionHeading(
              title: AppStrings.selectDate.tr(),
              trailing: AppText(
                text: monthLabel,
                variant: AppTextVariant.caption,
                fontWeight: FontWeight.w600,
                color: tokens.inkMuted,
                maxLines: 1,
              ),
            ),
            KazmoDateStrip(
              dates: dates,
              selectedDate: selected,
              onSelected: (date) =>
                  context.read<LoungeDetailsCubit>().selectDate(date),
            ),
          ],
        );
      },
    );
  }
}
