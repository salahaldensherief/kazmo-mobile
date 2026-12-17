import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/avatar/kazmo_avatar.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import '../profile_cubit.dart';
import '../profile_reward_labels.dart';
import '../profile_state.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<ProfileCubit, ProfileState>(
      buildWhen: (previous, current) =>
          previous.user != current.user ||
          previous.loyaltyStatus != current.loyaltyStatus,
      builder: (context, state) {
        final user = state.user;
        final name = user?.name ?? AppStrings.guestUser.tr();
        final phone = user?.phone ?? '';
        final tier = state.loyaltyStatus?.currentLevel ?? '';
        final parts = name
            .trim()
            .split(RegExp(r'\s+'))
            .where((e) => e.isNotEmpty)
            .take(2)
            .toList();
        final initials = parts.isNotEmpty
            ? parts.map((e) => e[0]).join().toUpperCase()
            : 'K';

        return Row(
          children: [
            KazmoAvatar(
              size: AppComponentTokens.mobileAvatarLg,
              tone: KazmoAvatarTone.purple,
              initials: initials,
              imageUrl: user?.avatarUrl,
            ),
            const SizedBox(width: AppSpacingTokens.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: name,
                    variant: AppTextVariant.heading,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: AppSpacingTokens.s4),
                    Directionality(
                      textDirection: ui.TextDirection.ltr,
                      child: AppText(
                        text: phone,
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  if (tier.isNotEmpty) ...[
                    const SizedBox(height: AppSpacingTokens.s4),
                    PlaySpotStatusPill(
                      label: ProfileRewardLabels.level(tier),
                      tone: PlaySpotStatusTone.accent,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            InkWell(
              onTap: () async {
                final result = await context.pushNamed(RouterKeys.editProfile);
                if (result == true && context.mounted) {
                  context.read<ProfileCubit>().getUserData();
                }
              },
              customBorder: const CircleBorder(),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppComponentTokens.minHitTarget,
                  minHeight: AppComponentTokens.minHitTarget,
                ),
                child: Center(
                  child: Container(
                    width: AppComponentTokens.iconButtonLarge,
                    height: AppComponentTokens.iconButtonLarge,
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.border),
                    ),
                    child: Icon(
                      TablerIcons.pencil,
                      color: tokens.ink2,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
