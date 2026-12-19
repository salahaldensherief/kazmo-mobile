import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../lounge_details_cubit.dart';
import '../lounge_details_state.dart';
import '../lounge_comparison_facts.dart';
import 'room_card/room_feature_item.dart';
import 'room_card/room_detail_chip.dart';

class LoungeRoomComparison extends StatelessWidget {
  const LoungeRoomComparison({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
        buildWhen: (a, b) => a.rooms != b.rooms,
        builder: (context, state) {
          if (state.rooms.isEmpty) return const SizedBox.shrink();
          final facts = LoungeComparisonFacts.fromRooms(
            state.rooms,
            isArabic: context.locale.languageCode == 'ar',
          );
          final colors = AppColorTokens.of(context);
          final rate = facts.minimumBaseRate;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Divider(height: 24, color: colors.border),
              AppText(
                text: AppStrings.loungeComparisonTitle.tr(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  AppText(
                    text: AppStrings.loungeComparisonRooms.tr(
                      namedArgs: {'count': '${facts.roomCount}'},
                    ),
                  ),
                  if (facts.maxCapacity > 0)
                    AppText(
                      text: AppStrings.loungeComparisonCapacity.tr(
                        namedArgs: {'count': '${facts.maxCapacity}'},
                      ),
                    ),
                ],
              ),
              if (rate != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacingTokens.s8),
                  child: AppText(
                    text: AppStrings.loungeComparisonFrom.tr(
                      namedArgs: {
                        'price': NumberFormat(
                          '#,##0.##',
                          context.locale.toLanguageTag(),
                        ).format(rate),
                      },
                    ),
                    style: AppTypographyTokens.caption().copyWith(
                      color: colors.ink2,
                    ),
                  ),
                ),
              if (facts.activities.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacingTokens.s12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: facts.activities
                        .map(
                          (a) =>
                              RoomDetailChip(label: a, themeColor: Colors.cyan),
                        )
                        .toList(),
                  ),
                ),
              if (facts.features.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacingTokens.s8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: facts.features
                        .map((f) => RoomFeatureItem(feature: f))
                        .toList(),
                  ),
                ),
            ],
          );
        },
      );
}
