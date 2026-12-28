import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

class ProfileMenuSection extends StatelessWidget {
  const ProfileMenuSection({super.key, this.level, this.referral});
  final Widget? level;
  final Widget? referral;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (level case final card?) ...[
          card,
          const SizedBox(height: AppSpacingTokens.s24),
        ],
        _MenuGroup(
          title: AppStrings.profileRewardsSection.tr(),
          children: [
            KazmoListRow(
              icon: TablerIcons.ticket,
              tone: KazmoListRowTone.accent,
              label: AppStrings.myRewards.tr(),
              subtitle: AppStrings.profileMenuVouchersSubtitle.tr(),
              onTap: () => context.pushNamed(RouterKeys.myVouchers),
            ),
            KazmoListRow(
              icon: TablerIcons.stars,
              tone: KazmoListRowTone.warning,
              label: AppStrings.redeemPoints.tr(),
              onTap: () => context.pushNamed(RouterKeys.redeemPoints),
            ),
            KazmoListRow(
              icon: TablerIcons.clock,
              tone: KazmoListRowTone.success,
              label: AppStrings.pointsHistory.tr(),
              subtitle: AppStrings.profileMenuPointsHistorySubtitle.tr(),
              isLast: true,
              onTap: () => context.pushNamed(RouterKeys.pointsHistory),
            ),
          ],
        ),
        const SizedBox(height: AppSpacingTokens.s24),
        _MenuGroup(
          title: AppStrings.profileActivitySection.tr(),
          children: [
            KazmoListRow(
              icon: TablerIcons.trophy,
              tone: KazmoListRowTone.warning,
              label: AppStrings.tournaments.tr(),
              subtitle: AppStrings.profileMenuTournamentsSubtitle.tr(),
              onTap: () => context.pushNamed(RouterKeys.tournaments),
            ),
            KazmoListRow(
              icon: TablerIcons.history,
              tone: KazmoListRowTone.accent,
              label: AppStrings.myTournamentHistory.tr(),
              onTap: () => context.pushNamed(RouterKeys.tournamentHistory),
            ),
            KazmoListRow(
              icon: TablerIcons.heart,
              tone: KazmoListRowTone.danger,
              label: AppStrings.favorite.tr(),
              subtitle: AppStrings.profileMenuFavoritesSubtitle.tr(),
              isLast: true,
              onTap: () => context.pushNamed(RouterKeys.favorites),
            ),
          ],
        ),
        if (referral case final card?) ...[
          const SizedBox(height: AppSpacingTokens.s12),
          card,
        ],
        const SizedBox(height: AppSpacingTokens.s24),
        _MenuGroup(
          title: AppStrings.profileSupportSection.tr(),
          children: [
            KazmoListRow(
              icon: TablerIcons.settings,
              tone: KazmoListRowTone.accent,
              label: AppStrings.settings.tr(),
              subtitle: AppStrings.profileMenuNotificationsSubtitle.tr(),
              onTap: () => context.pushNamed(RouterKeys.notificationSettings),
            ),
            KazmoListRow(
              icon: TablerIcons.help,
              tone: KazmoListRowTone.success,
              label: AppStrings.helpSupport.tr(),
              onTap: () => context.pushNamed(RouterKeys.helpSupport),
            ),
            KazmoListRow(
              icon: TablerIcons.file_text,
              tone: KazmoListRowTone.warning,
              label: AppStrings.termsOfService.tr(),
              isLast: true,
              onTap: () => context.pushNamed(RouterKeys.termsAndConditions),
            ),
          ],
        ),
      ],
    );
  }
}

class _MenuGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _MenuGroup({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacingTokens.s4,
            bottom: AppSpacingTokens.s8,
          ),
          child: AppText(
            text: title,
            variant: AppTextVariant.heading,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
          ),
        ),
        PlaySpotSurfaceCard(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacingTokens.s16,
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}
