import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import '../quick_rebook_cubit.dart';
import '../quick_rebook_state.dart';

class QuickRebookSlotsSection extends StatelessWidget {
  final QuickRebookState state;

  const QuickRebookSlotsSection({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final today = DateTime.now();
    final firstDate = DateTime(today.year, today.month, today.day);
    final lastDate = DateTime(today.year, today.month, today.day + 30);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppButton(
          content: ButtonContent(
            label: DateFormat.yMMMEd(
              context.locale.languageCode,
            ).format(state.selectedDate),
            icon: Icon(
              Icons.calendar_month_outlined,
              size: AppComponentTokens.extent18,
              color: colors.accent,
            ),
          ),
          buttonConfig: ButtonConfig(
            height: AppComponentTokens.extent46,
            backgroundColor: colors.surfaceSubtle,
            borderColor: colors.border,
            borderRadius: 999,
            textStyle: AppTypographyTokens.label().copyWith(
              color: colors.ink,

              fontWeight: FontWeight.w600,
            ),
          ),
          behavior: ButtonBehavior.tap(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: state.selectedDate,
                firstDate: firstDate,
                lastDate: lastDate,
              );
              if (picked != null && context.mounted) {
                await context.read<QuickRebookCubit>().changeDate(picked);
              }
            },
          ),
        ),
        const SizedBox(height: AppSpacingTokens.s8),
        if (state.suggestedDates.length > 1) ...[
          AppText(
            text: AppStrings.suggestedAlternativeDates.tr(),
            variant: AppTextVariant.caption,
            fontWeight: FontWeight.w600,
            color: colors.ink2,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          SizedBox(
            height: AppSpacingTokens.s48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: state.suggestedDates.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacingTokens.s8),
              itemBuilder: (context, index) {
                final date = state.suggestedDates[index];
                final isSelected =
                    date.year == state.selectedDate.year &&
                    date.month == state.selectedDate.month &&
                    date.day == state.selectedDate.day;
                final dateStr = DateFormat('E, d MMM').format(date);

                return GestureDetector(
                  onTap: () =>
                      context.read<QuickRebookCubit>().changeDate(date),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacingTokens.s12,
                      vertical: AppSpacingTokens.s8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.accentSoft
                          : colors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
                      border: Border.all(
                        color: isSelected ? colors.accent : colors.border,
                      ),
                    ),
                    child: Center(
                      child: AppText(
                        text: dateStr,
                        variant: AppTextVariant.overline,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected ? colors.accent : colors.ink2,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s12),
        ],
        AppText(
          text: AppStrings.quickRebookNearestSlots.tr(),
          variant: AppTextVariant.label,
          fontWeight: FontWeight.bold,
          color: colors.ink,
        ),
        const SizedBox(height: AppSpacingTokens.s8),
        if (state.availableSlots.isEmpty)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(AppSpacingTokens.s12),
            decoration: BoxDecoration(
              color: colors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppRadiusTokens.card),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  color: colors.ink2,
                  size: AppComponentTokens.extent16,
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                Expanded(
                  child: OpticalRowLabel(
                    child: AppText(
                      text: AppStrings.quickRebookNoSlots.tr(),
                      variant: AppTextVariant.overline,
                      color: colors.ink2,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: AppSpacingTokens.s48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: state.availableSlots.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacingTokens.s8),
              itemBuilder: (context, index) {
                final slot = state.availableSlots[index];
                final isSelected = state.selectedSlot == slot;

                return GestureDetector(
                  onTap: () =>
                      context.read<QuickRebookCubit>().selectSlot(slot),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacingTokens.s12,
                      vertical: AppSpacingTokens.s8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.accentSoft
                          : colors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadiusTokens.card),
                      border: Border.all(
                        color: isSelected ? colors.accent : colors.border,
                      ),
                    ),
                    child: Center(
                      child: AppText(
                        text: slot.format(context),
                        variant: AppTextVariant.caption,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected ? colors.accent : colors.ink,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
