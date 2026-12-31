import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/layout/app_dialog.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/layout/safe_bottom_spacer.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/profile/data/models/claim_referral_result.dart';
import 'package:kazmo/features/profile/data/models/redemption_option_model.dart';
import 'package:kazmo/features/profile/presentation/widgets/kazmo_reward_option.dart';

import 'profile_cubit.dart';
import 'profile_state.dart';
import 'widgets/loyalty_level_card.dart';
import 'widgets/loyalty_missions_section.dart';
import 'widgets/referral_card.dart';

class RedeemPointsScreen extends StatelessWidget {
  const RedeemPointsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isArabic = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';

    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == ProfileStatus.redeemSuccess) {
          final code = state.lastRedeemedVoucherCode?.trim() ?? '';
          if (code.isEmpty) {
            GameHudToast.show(
              context,
              AppStrings.rewardRedeemed.tr(),
              type: ToastType.success,
            );
            return;
          }
          AppDialog.show(
            context,
            type: AppDialogType.success,
            title: AppStrings.rewardRedeemed.tr(),
            description: AppStrings.rewardRedeemedDesc.tr(args: [code]),
            confirmText: AppStrings.copyCode.tr(),
            cancelText: AppStrings.myRewardsSnake.tr(),
            onConfirm: () {
              if (context.mounted) {
                Clipboard.setData(ClipboardData(text: code));
                GameHudToast.show(
                  context,
                  AppStrings.codeCopied.tr(),
                  type: ToastType.success,
                );
              }
            },
            onCancel: () => context.pushNamed(RouterKeys.myVouchers),
          );
        } else if (state.status == ProfileStatus.claimReferralResult) {
          final claimResult = state.claimResult;
          if (claimResult != null) {
            _handleClaimReferralResult(context, claimResult);
          }
        } else if (state.status == ProfileStatus.error &&
            (state.errorMessage?.isNotEmpty ?? false)) {
          GameHudToast.show(
            context,
            state.errorMessage ?? '',
            type: ToastType.error,
          );
        }
      },
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          child: Column(
            children: [
              KazmoAppBar(
                title: AppStrings.loyaltyDashboard.tr(),
                onBack: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.goNamed(RouterKeys.home);
                  }
                },
              ),
              Expanded(
                child: BlocBuilder<ProfileCubit, ProfileState>(
                  buildWhen: (previous, current) =>
                      previous.status != current.status ||
                      previous.user != current.user ||
                      previous.redemptionOptions != current.redemptionOptions ||
                      previous.redemptionOptionsFailed !=
                          current.redemptionOptionsFailed ||
                      previous.pointsBalance != current.pointsBalance,
                  builder: (context, state) {
                    if (state.status == ProfileStatus.loading &&
                        state.user == null) {
                      return const SingleChildScrollView(
                        padding: EdgeInsets.all(AppSpacingTokens.s16),
                        child: KazmoSkeleton(
                          variant: KazmoSkeletonVariant.list,
                          rows: 3,
                        ),
                      );
                    }

                    if (state.status == ProfileStatus.error &&
                        state.user == null) {
                      return Padding(
                        padding: const EdgeInsets.all(AppSpacingTokens.s16),
                        child: AppStateView.error(
                          title:
                              state.errorMessage ??
                              AppStrings.somethingWentWrong.tr(),
                          onRetry: () =>
                              context.read<ProfileCubit>().getUserData(),
                        ),
                      );
                    }

                    return SingleChildScrollView(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpacingTokens.s16,
                        AppSpacingTokens.s8,
                        AppSpacingTokens.s16,
                        AppSpacingTokens.s24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const LoyaltyLevelCard(compact: true),
                          const SizedBox(height: AppSpacingTokens.s16),
                          const LoyaltyMissionsSection(),
                          const SizedBox(height: AppSpacingTokens.s24),
                          Row(
                            children: [
                              Expanded(
                                child: AppText(
                                  text: AppStrings.redeemPoints.tr(),
                                  variant: AppTextVariant.heading,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.ink,
                                ),
                              ),
                              const SizedBox(width: AppSpacingTokens.s8),
                              AppText(
                                text: AppStrings.pointsAvailableSuffix.tr(
                                  args: ['${state.pointsBalance}'],
                                ),
                                variant: AppTextVariant.caption,
                                color: tokens.inkMuted,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacingTokens.s12),
                          if (state.redemptionOptions.isEmpty &&
                              state.redemptionOptionsFailed)
                            AppStateView.error(
                              title: AppStrings.somethingWentWrong.tr(),
                              onRetry: () =>
                                  context.read<ProfileCubit>().getUserData(),
                            )
                          else if (state.redemptionOptions.isEmpty)
                            AppStateView.empty(
                              title: AppStrings.noRewardsAvailable.tr(),
                              icon: Icons.card_giftcard_rounded,
                            )
                          else
                            Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < state.redemptionOptions.length;
                                  i++
                                ) ...[
                                  if (i > 0)
                                    const SizedBox(
                                      height: AppSpacingTokens.s12,
                                    ),
                                  _RedemptionOptionItem(
                                    isArabic: isArabic,
                                    currentBalance: state.pointsBalance,
                                    option: state.redemptionOptions[i],
                                  ),
                                ],
                              ],
                            ),
                          const SizedBox(height: AppSpacingTokens.s24),
                          const ReferralCard(),
                          const SafeBottomSpacer(extraPadding: 24),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleClaimReferralResult(
    BuildContext context,
    ClaimReferralResult claimResult,
  ) {
    switch (claimResult.status) {
      case ClaimReferralStatus.success:
        GameHudToast.show(
          context,
          AppStrings.referralActivatedSuccess.tr(),
          type: ToastType.success,
        );
      case ClaimReferralStatus.alreadyClaimed:
        GameHudToast.show(
          context,
          AppStrings.referralAlreadyClaimed.tr(),
          type: ToastType.info,
        );
      case ClaimReferralStatus.emailUnconfirmed:
        AppDialog.show(
          context,
          type: AppDialogType.confirm,
          title: AppStrings.confirmEmailFirst.tr(),
          description: AppStrings.confirmEmailFirst.tr(),
          confirmText: AppStrings.resendVerificationEmail.tr(),
          onConfirm: () async {
            final res = await context
                .read<ProfileCubit>()
                .resendVerificationEmail();
            if (!context.mounted) return;
            res.fold(
              (failure) => GameHudToast.show(
                context,
                failure.message.tr(),
                type: ToastType.error,
              ),
              (_) => GameHudToast.show(
                context,
                AppStrings.otpSentTo.tr(),
                type: ToastType.success,
              ),
            );
          },
        );
      case ClaimReferralStatus.invalidCode:
        GameHudToast.show(
          context,
          AppStrings.invalidReferralCode.tr(),
          type: ToastType.error,
        );
      case ClaimReferralStatus.error:
        GameHudToast.show(
          context,
          claimResult.messageKey.tr(),
          type: ToastType.error,
        );
    }
  }
}

class _RedemptionOptionItem extends StatelessWidget {
  final bool isArabic;
  final int currentBalance;
  final RedemptionOptionModel option;

  const _RedemptionOptionItem({
    required this.isArabic,
    required this.currentBalance,
    required this.option,
  });

  @override
  Widget build(BuildContext context) {
    final isFreeHour = option.rewardType == 'free_hour';
    final valueLabel = isFreeHour
        ? AppStrings.oneHourSession.tr()
        : AppStrings.egpDiscount.tr(
            args: [option.rewardValue.toInt().toString()],
          );

    return KazmoRewardOption(
      title: option.getTitle(isArabic),
      valueLabel: valueLabel,
      description: option.getDescription(isArabic),
      pointsCost: option.pointsCost,
      currentBalance: currentBalance,
      isFreeHour: isFreeHour,
      onRedeem: () => context.read<ProfileCubit>().redeemPoints(option.id),
    );
  }
}
