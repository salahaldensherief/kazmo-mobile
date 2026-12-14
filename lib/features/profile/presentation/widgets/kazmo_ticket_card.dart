import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/play_spot_icons.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/layout/ticket_tear_divider.dart';
import 'package:playspot/art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class KazmoTicketCard extends StatelessWidget {
  final String statusLabel;
  final PlaySpotStatusTone statusTone;
  final String title;
  final String dateLabel;
  final String code;
  final String? expiryLabel;
  final bool isUrgentExpiry;
  final bool isInactive;
  final bool isFreeHour;
  final VoidCallback? onCopy;

  const KazmoTicketCard({
    super.key,
    required this.statusLabel,
    required this.statusTone,
    required this.title,
    required this.dateLabel,
    required this.code,
    this.expiryLabel,
    this.isUrgentExpiry = false,
    this.isInactive = false,
    this.isFreeHour = false,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final codeColor = isInactive
        ? tokens.inkMuted
        : isFreeHour
        ? tokens.success
        : tokens.accent;

    return Opacity(
      opacity: isInactive ? 0.55 : 1.0,
      child: PlaySpotSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PlaySpotStatusPill(label: statusLabel, tone: statusTone),
                const Spacer(),
                if (!isInactive &&
                    expiryLabel != null &&
                    (expiryLabel?.isNotEmpty ?? false))
                  Flexible(
                    child: AppText(
                      text: expiryLabel ?? '',
                      variant: AppTextVariant.caption,
                      fontWeight: FontWeight.w600,
                      color: isUrgentExpiry ? tokens.danger : tokens.ink2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.accentSoft,
                    borderRadius: AppRadiusTokens.controlBorderRadius,
                  ),
                  child: const Center(
                    child: PlaySpotSvgIcon(PlaySpotIcons.voucherStub, size: 22),
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: title,
                        variant: AppTextVariant.heading,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: dateLabel,
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            const TicketTearDivider(horizontalBleed: AppSpacingTokens.s16),
            const SizedBox(height: AppSpacingTokens.s8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: AppStrings.promoCode.tr().toUpperCase(),
                        variant: AppTextVariant.overline,
                        color: tokens.inkMuted,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      Directionality(
                        textDirection: ui.TextDirection.ltr,
                        child: AppText(
                          text: code,
                          variant: AppTextVariant.subheading,
                          fontWeight: FontWeight.w700,
                          color: codeColor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s12),
                AppButton(
                  size: AppButtonSize.compact,
                  variant: isInactive
                      ? AppButtonVariant.secondary
                      : AppButtonVariant.soft,
                  content: ButtonContent(label: AppStrings.copyCode.tr()),
                  behavior: ButtonBehavior.tap(
                    isEnabled: code.isNotEmpty && onCopy != null,
                    onTap: onCopy,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
