import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/theme/app_color_tokens.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import '../../data/models/booking_model.dart';
import '../quick_rebook_state.dart';

class QuickRebookSetupSummary extends StatelessWidget {
  final BookingModel booking;
  final QuickRebookState state;

  const QuickRebookSetupSummary({
    super.key,
    required this.booking,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final isArabic = context.locale.languageCode == 'ar';
    final loungeName = state.lounge?.name ?? booking.loungeName;
    final roomName = state.room?.getDisplayTitle(isArabic) ?? booking.roomName;
    final playMode = state.pastBooking?.playMode == 'multi'
        ? AppStrings.multiPlay.tr()
        : AppStrings.singlePlay.tr();
    final durationHours = state.durationMinutes / 60;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(AppSpacingTokens.s16),
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.storefront_rounded,
                    color: colors.accent,
                    size: AppComponentTokens.extent16,
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                  Expanded(
                    child: OpticalRowLabel(
                      child: AppText(
                        text: '$loungeName • $roomName',
                        variant: AppTextVariant.label,
                        fontWeight: FontWeight.bold,
                        color: colors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              Row(
                children: [
                  Icon(
                    Icons.gamepad_outlined,
                    color: colors.ink2,
                    size: AppComponentTokens.extent14,
                  ),
                  const SizedBox(width: AppSpacingTokens.s4),
                  Expanded(
                    child: OpticalRowLabel(
                      child: AppText(
                        text:
                            '$playMode • ${durationHours.toStringAsFixed(durationHours % 1 == 0 ? 0 : 1)} ${AppStrings.hour.tr()}',
                        variant: AppTextVariant.overline,
                        color: colors.ink2,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (state.removedAddonNames.isNotEmpty) ...[
          const SizedBox(height: AppSpacingTokens.s16),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(AppSpacingTokens.s12),
            decoration: BoxDecoration(
              color: colors.warningSoft,
              borderRadius: BorderRadius.circular(AppRadiusTokens.card),
              border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: colors.warning,
                  size: AppComponentTokens.extent18,
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                Expanded(
                  child: OpticalRowLabel(
                    child: AppText(
                      text: AppStrings.quickRebookRemovedAddons.tr(
                        args: [state.removedAddonNames.join(', ')],
                      ),
                      variant: AppTextVariant.overline,
                      color: colors.warning,
                      overflow: TextOverflow.visible,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
