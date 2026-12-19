import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_loader.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import '../active_session_cubit.dart';
import '../active_session_state.dart';
import 'action_card.dart';

class QuickActions extends StatelessWidget {
  const QuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveSessionCubit, ActiveSessionState>(
      buildWhen: (prev, curr) =>
          prev.extendStatus != curr.extendStatus ||
          prev.session != curr.session,
      builder: (context, state) {
        final colors = AppColorTokens.of(context);
        final isLoading = state.extendStatus == ActionStatus.loading;
        final session = state.session;
        final cubit = context.read<ActiveSessionCubit>();

        final cost15 = cubit.calculateExtensionCost(15);
        final cost30 = cubit.calculateExtensionCost(30);
        final cost60 = cubit.calculateExtensionCost(60);

        final isPending = session?.isExtensionPending ?? false;
        final isRejected = session?.isExtensionRejected ?? false;
        final pendingMins = session?.requestedExtensionMinutes ?? 30;

        if (isPending) {
          return Container(
            width: double.infinity,
            padding: EdgeInsets.all(AppSpacingTokens.s16),
            decoration: BoxDecoration(
              color: colors.warningSoft,
              borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
              border: Border.all(
                color: colors.warning.withValues(alpha: 0.4),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(AppSpacingTokens.s12),
                  decoration: BoxDecoration(
                    color: colors.warning.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(
                    width: AppSpacingTokens.s20,
                    height: AppComponentTokens.extent20,
                    child: AppLoader(
                      size: 20,
                      strokeWidth: 2.5,
                      color: colors.warning,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppText(
                        text: AppStrings.extensionPendingTitle.tr(),
                        variant: AppTextVariant.subheading,
                        fontWeight: FontWeight.bold,
                        color: colors.warning,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: AppStrings.extensionPendingSubtitle.tr(
                          args: [pendingMins.toString()],
                        ),
                        variant: AppTextVariant.caption,
                        color: colors.ink2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        if (isRejected) {
          return Container(
            width: double.infinity,
            padding: EdgeInsets.all(AppSpacingTokens.s16),
            decoration: BoxDecoration(
              color: colors.dangerSoft,
              borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
              border: Border.all(
                color: colors.danger.withValues(alpha: 0.4),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(AppSpacingTokens.s12),
                  decoration: BoxDecoration(
                    color: colors.danger.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.cancel_rounded,
                    color: colors.danger,
                    size: AppComponentTokens.extent22,
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppText(
                        text: AppStrings.extensionDeclinedTitle.tr(),
                        variant: AppTextVariant.subheading,
                        fontWeight: FontWeight.bold,
                        color: colors.danger,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: AppStrings.extensionDeclinedSubtitle.tr(),
                        variant: AppTextVariant.caption,
                        color: colors.ink2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.add_alarm_rounded,
                  color: colors.accent,
                  size: AppComponentTokens.extent18,
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                OpticalRowLabel(
                  child: AppText(
                    text: AppStrings.extendTime.tr(),
                    variant: AppTextVariant.subheading,
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            Row(
              children: [
                ActionCard(
                  label: AppStrings.min15.tr(),
                  mins: 15,
                  cost: cost15,
                  isLoading: isLoading,
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                ActionCard(
                  label: AppStrings.min30.tr(),
                  mins: 30,
                  cost: cost30,
                  isLoading: isLoading,
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                ActionCard(
                  label: AppStrings.hr1.tr(),
                  mins: 60,
                  cost: cost60,
                  isLoading: isLoading,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
