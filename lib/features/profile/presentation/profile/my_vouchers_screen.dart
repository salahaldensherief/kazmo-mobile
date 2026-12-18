import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/layout/safe_bottom_spacer.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:playspot/features/profile/presentation/widgets/kazmo_ticket_card.dart';

import 'profile_cubit.dart';
import 'profile_reward_labels.dart';
import 'profile_state.dart';

class MyVouchersScreen extends StatefulWidget {
  const MyVouchersScreen({super.key});

  @override
  State<MyVouchersScreen> createState() => _MyVouchersScreenState();
}

class _MyVouchersScreenState extends State<MyVouchersScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final tokens = AppColorTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Column(
          children: [
            KazmoAppBar(
              title: AppStrings.myRewardsSnake.tr(),
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.goNamed(RouterKeys.home);
                }
              },
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
                AppSpacingTokens.s16,
                AppSpacingTokens.s12,
              ),
              child: BlocSelector<ProfileCubit, ProfileState, int>(
                selector: (state) => state.myVouchers
                    .where((v) => v['status'] == 'active')
                    .length,
                builder: (context, activeCount) {
                  return KazmoSegmentedControl(
                    labels: [
                      '${AppStrings.available.tr()} ($activeCount)',
                      AppStrings.used.tr(),
                      AppStrings.expired.tr(),
                    ],
                    selectedIndex: _selectedTab,
                    onChanged: (index) => setState(() => _selectedTab = index),
                  );
                },
              ),
            ),
            Expanded(
              child: BlocBuilder<ProfileCubit, ProfileState>(
                buildWhen: (previous, current) =>
                    previous.myVouchers != current.myVouchers ||
                    previous.status != current.status,
                builder: (context, state) {
                  if (state.status == ProfileStatus.loading) {
                    return const SingleChildScrollView(
                      padding: EdgeInsets.all(AppSpacingTokens.s16),
                      child: KazmoSkeleton(
                        variant: KazmoSkeletonVariant.ticket,
                      ),
                    );
                  }

                  if (state.status == ProfileStatus.error &&
                      state.myVouchers.isEmpty) {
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

                  final targetStatus = switch (_selectedTab) {
                    0 => 'active',
                    1 => 'used',
                    _ => 'expired',
                  };
                  final filtered = state.myVouchers
                      .where((v) => v['status'] == targetStatus)
                      .toList();

                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacingTokens.s16),
                      child: AppStateView.empty(
                        title: AppStrings.noVouchers.tr(),
                        icon: Icons.confirmation_number_outlined,
                        actionLabel: AppStrings.redeemPoints.tr(),
                        onAction: () =>
                            context.pushNamed(RouterKeys.redeemPoints),
                      ),
                    );
                  }

                  final locale =
                      Localizations.maybeLocaleOf(context) ??
                      const Locale('en');

                  return ListView.separated(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpacingTokens.s16,
                      AppSpacingTokens.s4,
                      AppSpacingTokens.s16,
                      AppSpacingTokens.s16,
                    ),
                    itemCount: filtered.length + 1,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacingTokens.s12),
                    itemBuilder: (context, index) {
                      if (index == filtered.length) {
                        return const SafeBottomSpacer();
                      }
                      return _VoucherTicketItem(
                        voucher: filtered[index],
                        localeTag: locale.toString(),
                        onCopy: (code) => _copyCode(context, code),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _copyCode(BuildContext context, String code) {
    if (code.isEmpty) return;
    Clipboard.setData(ClipboardData(text: code));
    GameHudToast.show(
      context,
      AppStrings.codeCopied.tr(),
      type: ToastType.success,
    );
  }
}

class _VoucherTicketItem extends StatelessWidget {
  final Map<String, dynamic> voucher;
  final String localeTag;
  final ValueChanged<String> onCopy;

  const _VoucherTicketItem({
    required this.voucher,
    required this.localeTag,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final isExpired = voucher['status'] == 'expired';
    final isUsed = voucher['status'] == 'used';
    final isInactive = isExpired || isUsed;
    final isFreeHour = voucher['reward_type'] == 'free_hour';
    final code = voucher['code']?.toString() ?? '';

    final statusLabel = isUsed
        ? AppStrings.used.tr()
        : isExpired
        ? AppStrings.expired.tr()
        : AppStrings.available.tr();
    final statusTone = isInactive
        ? PlaySpotStatusTone.neutral
        : PlaySpotStatusTone.success;

    final rewardTitle = isFreeHour
        ? AppStrings.freeHourReward.tr()
        : AppStrings.egpDiscount.tr(
            args: [voucher['reward_value']?.toString() ?? ''],
          );

    final expiry = DateTime.tryParse(voucher['expires_at']?.toString() ?? '');
    String? expiryLabel;
    var isUrgent = false;
    if (!isInactive && expiry != null) {
      final daysLeft = (expiry.difference(DateTime.now()).inSeconds / 86400)
          .ceil()
          .clamp(0, 999999);
      isUrgent = daysLeft < 5;
      expiryLabel = 'profile_rewards.days_left'.tr(
        namedArgs: {'count': daysLeft.toString()},
      );
    }

    return KazmoTicketCard(
      statusLabel: statusLabel,
      statusTone: statusTone,
      title: rewardTitle,
      dateLabel: ProfileRewardLabels.date(voucher, localeTag),
      code: code,
      expiryLabel: expiryLabel,
      isUrgentExpiry: isUrgent,
      isInactive: isInactive,
      isFreeHour: isFreeHour,
      onCopy: code.isNotEmpty ? () => onCopy(code) : null,
    );
  }
}
