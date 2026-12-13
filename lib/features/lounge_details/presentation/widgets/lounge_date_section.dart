import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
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
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (previous, current) =>
          previous.selectedDate != current.selectedDate,
      builder: (context, state) {
        final today = DateUtils.dateOnly(DateTime.now());
        final dates = List<DateTime>.generate(
          dayCount,
          (index) => today.add(Duration(days: index)),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoungeSectionHeading(title: AppStrings.selectDate.tr()),
            KazmoDateStrip(
              dates: dates,
              selectedDate: state.selectedDate ?? today,
              onSelected: (date) =>
                  context.read<LoungeDetailsCubit>().selectDate(date),
            ),
          ],
        );
      },
    );
  }
}
