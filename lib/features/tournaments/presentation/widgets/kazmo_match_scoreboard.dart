import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_component_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/avatar/kazmo_avatar.dart';
import '../../../../art_core/widgets/text/app_text.dart';

/// Dark live-surface match scoreboard for [TournamentMatchScreen].
class KazmoMatchScoreboard extends StatelessWidget {
  final String player1Name;
  final String? player1Avatar;
  final String player2Name;
  final String? player2Avatar;
  final int player1Score;
  final int player2Score;
  final bool isEditable;
  final String? formatCaption;
  final VoidCallback onDecrementPlayer1;
  final VoidCallback onIncrementPlayer1;
  final VoidCallback onDecrementPlayer2;
  final VoidCallback onIncrementPlayer2;

  const KazmoMatchScoreboard({
    super.key,
    required this.player1Name,
    this.player1Avatar,
    required this.player2Name,
    this.player2Avatar,
    required this.player1Score,
    required this.player2Score,
    required this.isEditable,
    this.formatCaption,
    required this.onDecrementPlayer1,
    required this.onIncrementPlayer1,
    required this.onDecrementPlayer2,
    required this.onIncrementPlayer2,
  });

  String _initials(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ').trim();
    final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final caption = formatCaption?.trim();

    return Container(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      decoration: BoxDecoration(
        color: tokens.live,
        borderRadius: AppRadiusTokens.cardBorderRadius,
      ),
      child: Column(
        children: [
          AppText(
            text: AppStrings.matchDetails.tr(),
            variant: AppTextVariant.overline,
            color: Colors.white.withValues(alpha: 0.65),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacingTokens.s16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ScoreboardPlayerColumn(
                  name: player1Name,
                  initials: _initials(player1Name),
                  avatarUrl: player1Avatar,
                  tone: KazmoAvatarTone.accent,
                  statusText: '',
                  statusColor: tokens.success,
                  isEditable: isEditable,
                  onDecrement: onDecrementPlayer1,
                  onIncrement: onIncrementPlayer1,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacingTokens.s8,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacingTokens.s8),
                    Directionality(
                      textDirection: ui.TextDirection.ltr,
                      child: AppText(
                        text: '$player1Score : $player2Score',
                        variant: AppTextVariant.display,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        textDirection: ui.TextDirection.ltr,
                        style: const TextStyle(
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: AppStrings.matchResult.tr(),
                      variant: AppTextVariant.overline,
                      color: Colors.white.withValues(alpha: 0.6),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _ScoreboardPlayerColumn(
                  name: player2Name,
                  initials: _initials(player2Name),
                  avatarUrl: player2Avatar,
                  tone: KazmoAvatarTone.soft,
                  statusText: '',
                  statusColor: Colors.white.withValues(alpha: 0.65),
                  isEditable: isEditable,
                  onDecrement: onDecrementPlayer2,
                  onIncrement: onIncrementPlayer2,
                ),
              ),
            ],
          ),
          if (caption != null && caption.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s12),
            AppText(
              text: caption,
              variant: AppTextVariant.caption,
              color: Colors.white.withValues(alpha: 0.65),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _ScoreboardPlayerColumn extends StatelessWidget {
  final String name;
  final String initials;
  final String? avatarUrl;
  final KazmoAvatarTone tone;
  final String statusText;
  final Color statusColor;
  final bool isEditable;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _ScoreboardPlayerColumn({
    required this.name,
    required this.initials,
    required this.avatarUrl,
    required this.tone,
    required this.statusText,
    required this.statusColor,
    required this.isEditable,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        avatarUrl != null && (avatarUrl?.trim().isNotEmpty ?? false);
    return Column(
      children: [
        KazmoAvatar(
          size: AppComponentTokens.mobileAvatarMd,
          initials: initials,
          tone: hasPhoto ? KazmoAvatarTone.photo : tone,
          imageUrl: hasPhoto ? avatarUrl : null,
        ),
        const SizedBox(height: AppSpacingTokens.s8),
        AppText(
          text: name,
          variant: AppTextVariant.bodyStrong,
          color: Colors.white,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (statusText.isNotEmpty) ...[
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: statusText,
            variant: AppTextVariant.overline,
            color: statusColor,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (isEditable) ...[
          const SizedBox(height: AppSpacingTokens.s8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ScoreStepButton(
                icon: TablerIcons.minus,
                semanticLabel: '- $name',
                onTap: onDecrement,
              ),
              _ScoreStepButton(
                icon: TablerIcons.plus,
                semanticLabel: '+ $name',
                highlight: true,
                onTap: onIncrement,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ScoreStepButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final bool highlight;
  final VoidCallback onTap;

  const _ScoreStepButton({
    required this.icon,
    required this.semanticLabel,
    this.highlight = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkResponse(
        onTap: onTap,
        radius: AppComponentTokens.minHitTarget / 2,
        child: SizedBox(
          width: AppComponentTokens.minHitTarget,
          height: AppComponentTokens.minHitTarget,
          child: Center(
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: highlight
                    ? tokens.accent
                    : Colors.white.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
          ),
        ),
      ),
    );
  }
}
