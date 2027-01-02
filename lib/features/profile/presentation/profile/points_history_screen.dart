import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/art_core/widgets/layout/app_refresh_indicator.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/layout/safe_bottom_spacer.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

import 'profile_cubit.dart';
import 'profile_reward_labels.dart';
import 'profile_state.dart';

enum _PointsFilter { all, earned, redeemed }

class PointsHistoryScreen extends StatefulWidget {
  const PointsHistoryScreen({super.key});

  @override
  State<PointsHistoryScreen> createState() => _PointsHistoryScreenState();
}

class _PointsHistoryScreenState extends State<PointsHistoryScreen> {
  _PointsFilter _filter = _PointsFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProfileCubit>().loadPointsHistory(refresh: true);
      }
    });
  }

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
              title: AppStrings.pointsHistory.tr(),
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.goNamed(RouterKeys.home);
                }
              },
            ),
            const Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
                AppSpacingTokens.s16,
                AppSpacingTokens.s12,
              ),
              child: _PointsBalanceBanner(),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacingTokens.s16,
              ),
              child: Wrap(
                spacing: AppSpacingTokens.s8,
                runSpacing: AppSpacingTokens.s8,
                children: [
                  PlaySpotFilterPill(
                    label: AppStrings.all.tr(),
                    selected: _filter == _PointsFilter.all,
                    onTap: () => setState(() => _filter = _PointsFilter.all),
                  ),
                  PlaySpotFilterPill(
                    label: '+ ${AppStrings.points.tr()}',
                    selected: _filter == _PointsFilter.earned,
                    onTap: () => setState(() => _filter = _PointsFilter.earned),
                  ),
                  PlaySpotFilterPill(
                    label: AppStrings.redeem.tr(),
                    selected: _filter == _PointsFilter.redeemed,
                    onTap: () =>
                        setState(() => _filter = _PointsFilter.redeemed),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            Expanded(
              child: BlocBuilder<ProfileCubit, ProfileState>(
                buildWhen: (previous, current) =>
                    previous.pointsHistory != current.pointsHistory ||
                    previous.status != current.status ||
                    previous.isLoadingMorePointsHistory !=
                        current.isLoadingMorePointsHistory ||
                    previous.hasMorePointsHistory !=
                        current.hasMorePointsHistory ||
                    previous.pointsHistoryFailed != current.pointsHistoryFailed,
                builder: (context, state) {
                  if ((state.status == ProfileStatus.loading ||
                          state.isLoadingMorePointsHistory) &&
                      state.pointsHistory.isEmpty) {
                    return const SingleChildScrollView(
                      padding: EdgeInsets.all(AppSpacingTokens.s16),
                      child: KazmoSkeleton(
                        variant: KazmoSkeletonVariant.list,
                        rows: 4,
                      ),
                    );
                  }

                  if (state.pointsHistory.isEmpty) {
                    if (state.pointsHistoryFailed) {
                      return Padding(
                        padding: const EdgeInsets.all(AppSpacingTokens.s16),
                        child: AppStateView.error(
                          onRetry: () => context
                              .read<ProfileCubit>()
                              .loadPointsHistory(refresh: true),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacingTokens.s16),
                      child: AppStateView.empty(
                        title: AppStrings.noPointsHistory.tr(),
                        icon: Icons.stars_rounded,
                      ),
                    );
                  }

                  final filtered = state.pointsHistory.where((item) {
                    final pts = (item['points'] as num?)?.toInt() ?? 0;
                    return switch (_filter) {
                      _PointsFilter.all => true,
                      _PointsFilter.earned => pts >= 0,
                      _PointsFilter.redeemed => pts < 0,
                    };
                  }).toList();

                  // A matching entry may be on a later page. Keep paging and retry reachable.
                  if (filtered.isEmpty &&
                      !state.hasMorePointsHistory &&
                      !state.pointsHistoryFailed &&
                      !state.isLoadingMorePointsHistory) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacingTokens.s16),
                      child: AppStateView.empty(
                        title: AppStrings.noPointsHistory.tr(),
                        icon: Icons.stars_rounded,
                      ),
                    );
                  }

                  return AppRefreshIndicator(
                    onRefresh: () => context
                        .read<ProfileCubit>()
                        .loadPointsHistory(refresh: true),
                    child: ListView.separated(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpacingTokens.s16,
                        AppSpacingTokens.s8,
                        AppSpacingTokens.s16,
                        AppSpacingTokens.s16,
                      ),
                      itemCount: filtered.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacingTokens.s12),
                      itemBuilder: (context, index) {
                        if (index == filtered.length) {
                          return _PointsHistoryFooter(
                            isLoadingMore: state.isLoadingMorePointsHistory,
                            hasMore: state.hasMorePointsHistory,
                            failed: state.pointsHistoryFailed,
                          );
                        }
                        return _PointsTransactionCard(item: filtered[index]);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PointsBalanceBanner extends StatelessWidget {
  const _PointsBalanceBanner();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      buildWhen: (previous, current) =>
          previous.pointsBalance != current.pointsBalance,
      builder: (context, state) {
        final formatted = NumberFormat.decimalPattern(
          'en',
        ).format(state.pointsBalance);
        return PlaySpotSurfaceCard(
          tone: PlaySpotCardTone.dark,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: AppStrings.yourBalance.tr().toUpperCase(),
                      variant: AppTextVariant.overline,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    Row(
                      children: [
                        Directionality(
                          textDirection: ui.TextDirection.ltr,
                          child: AppText(
                            text: formatted,
                            variant: AppTextVariant.timer,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: AppSpacingTokens.s8),
                        PlaySpotStatusPill(
                          label: AppStrings.points.tr(),
                          tone: PlaySpotStatusTone.darkSoft,
                          icon: Icons.star_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PointsTransactionCard extends StatelessWidget {
  final Map<String, dynamic> item;

  const _PointsTransactionCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final points = (item['points'] as num?)?.toInt() ?? 0;
    final isPositive = points >= 0;
    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('en');
    final isArabic = locale.languageCode == 'ar';
    final statusColor = isPositive ? tokens.success : tokens.warning;
    final statusSoft = isPositive ? tokens.successSoft : tokens.warningSoft;

    final type = (item['type'] ?? item['transaction_type'] ?? '').toString();
    final localizedDescription =
        item[isArabic ? 'description_ar' : 'description_en']?.toString();
    final description =
        localizedDescription != null && localizedDescription.trim().isNotEmpty
        ? localizedDescription
        : ProfileRewardLabels.transaction(
            type,
            item['description']?.toString(),
          );
    final createdAtStr = item['created_at']?.toString();
    final createdAt = createdAtStr != null && createdAtStr.isNotEmpty
        ? DateTime.tryParse(createdAtStr)
        : null;

    return PlaySpotSurfaceCard(
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: statusSoft,
              borderRadius: AppRadiusTokens.controlBorderRadius,
            ),
            child: Icon(
              isPositive
                  ? Icons.add_rounded
                  : Icons.confirmation_number_outlined,
              color: statusColor,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: description,
                  variant: AppTextVariant.bodyStrong,
                  color: tokens.ink,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (createdAt != null) ...[
                  const SizedBox(height: AppSpacingTokens.s4),
                  AppText(
                    text: DateFormat.yMMMd(
                      locale.toString(),
                    ).add_jm().format(createdAt.toLocal()),
                    variant: AppTextVariant.caption,
                    color: tokens.ink2,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          Directionality(
            textDirection: ui.TextDirection.ltr,
            child: AppText(
              text: '${isPositive ? '+' : ''}$points',
              variant: AppTextVariant.subheading,
              fontWeight: FontWeight.w700,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _PointsHistoryFooter extends StatelessWidget {
  final bool isLoadingMore;
  final bool hasMore;
  final bool failed;

  const _PointsHistoryFooter({
    required this.isLoadingMore,
    required this.hasMore,
    required this.failed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (hasMore || failed || isLoadingMore)
          AppButton(
            block: true,
            variant: AppButtonVariant.secondary,
            loading: isLoadingMore,
            content: ButtonContent(
              label: failed
                  ? AppStrings.retry.tr()
                  : AppStrings.pointsHistoryLoadMore.tr(),
            ),
            behavior: ButtonBehavior.tap(
              isEnabled: !isLoadingMore,
              onTap: () => context.read<ProfileCubit>().loadPointsHistory(),
            ),
          ),
        const SafeBottomSpacer(),
      ],
    );
  }
}
