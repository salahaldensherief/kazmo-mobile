import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/avatar/kazmo_avatar.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class KazmoHomeHeader extends StatelessWidget {
  final String greeting;
  final String locationText;
  final bool showLocationAction;
  final VoidCallback? onLocationTap;
  final int pointsBalance;
  final String initials;
  final VoidCallback? onProfileTap;

  const KazmoHomeHeader({
    super.key,
    required this.greeting,
    required this.locationText,
    required this.showLocationAction,
    this.onLocationTap,
    required this.pointsBalance,
    required this.initials,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s24,
        AppSpacingTokens.s16,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: greeting,
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                _LocationRow(
                  text: locationText,
                  isActionable: showLocationAction,
                  onTap: onLocationTap,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          _PointsPill(balance: pointsBalance),
          const SizedBox(width: AppSpacingTokens.s8),
          Semantics(
            button: onProfileTap != null,
            label: AppStrings.profile.tr(),
            child: InkWell(
              onTap: onProfileTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: AppComponentTokens.minHitTarget,
                height: AppComponentTokens.minHitTarget,
                child: Center(
                  child: KazmoAvatar(
                    size: AppComponentTokens.mobileAvatarSm,
                    tone: KazmoAvatarTone.purple,
                    initials: initials,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  final String text;
  final bool isActionable;
  final VoidCallback? onTap;

  const _LocationRow({
    required this.text,
    required this.isActionable,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final row = Row(
      children: [
        Icon(
          Icons.place_outlined,
          size: 14,
          color: isActionable ? tokens.accent : tokens.ink2,
        ),
        const SizedBox(width: AppSpacingTokens.s4),
        Expanded(
          child: OpticalRowLabel(
            child: AppText(
              text: text,
              variant: AppTextVariant.caption,
              fontWeight: isActionable ? FontWeight.w600 : FontWeight.w400,
              color: isActionable ? tokens.accent : tokens.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
    if (onTap == null) return row;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadiusTokens.badgeBorderRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppComponentTokens.minHitTarget,
          ),
          child: Align(alignment: AlignmentDirectional.centerStart, child: row),
        ),
      ),
    );
  }
}

class _PointsPill extends StatelessWidget {
  final int balance;

  static const double _pillHeight = 34;

  const _PointsPill({required this.balance});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: '${AppStrings.points.tr()} $balance',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.pushNamed(RouterKeys.pointsHistory),
          borderRadius: AppRadiusTokens.pillBorderRadius,
          child: SizedBox(
            height: AppComponentTokens.minHitTarget,
            child: Center(
              child: Container(
                height: _pillHeight,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacingTokens.s12,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: AppRadiusTokens.pillBorderRadius,
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded, size: 16, color: tokens.warning),
                    const SizedBox(width: AppSpacingTokens.s4),
                    Directionality(
                      textDirection: ui.TextDirection.ltr,
                      child: Transform.translate(
                        offset: const Offset(0, 1),
                        child: OpticalRowLabel(
                          child: AppText(
                            text: '$balance',
                            variant: AppTextVariant.label,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
