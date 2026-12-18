import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class ProfileMenuSection extends StatelessWidget {
  const ProfileMenuSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
        const SizedBox(height: AppSpacingTokens.s16),
        _MenuGroup(
          title: AppStrings.profileRewardsSection.tr(),
          children: [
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
              onTap: () => context.pushNamed(RouterKeys.pointsHistory),
            ),
            KazmoListRow(
              icon: TablerIcons.ticket,
              tone: KazmoListRowTone.accent,
              label: AppStrings.myRewards.tr(),
              subtitle: AppStrings.profileMenuVouchersSubtitle.tr(),
              isLast: true,
              onTap: () => context.pushNamed(RouterKeys.myVouchers),
            ),
          ],
        ),
        const SizedBox(height: AppSpacingTokens.s16),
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
          padding: const EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
          child: Column(children: children),
        ),
      ],
    );
  }
}
