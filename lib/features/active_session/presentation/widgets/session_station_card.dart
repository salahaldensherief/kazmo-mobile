import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/badges/play_spot_status_pill.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../domain/entities/active_session.dart';

/// Lounge / room / session-code identity card.
class SessionStationCard extends StatelessWidget {
  final ActiveSession session;

  const SessionStationCard({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final details = <String>[
      if (session.roomName.trim().isNotEmpty) session.roomName.trim(),
      if (session.deviceName.trim().isNotEmpty) session.deviceName.trim(),
      '${AppStrings.sessionLabel.tr()} ${_shortCode(session.bookingId)}',
    ].join(' \u00b7 ');

    return PlaySpotSurfaceCard(
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tokens.accentSoft,
              borderRadius: BorderRadius.circular(AppRadiusTokens.control),
            ),
            child: Icon(
              Icons.sports_esports_rounded,
              size: 19,
              color: tokens.accent,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: session.loungeName,
                  variant: AppTextVariant.bodyStrong,
                  color: tokens.ink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: details,
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          PlaySpotStatusPill(
            label: AppStrings.vipLabel.tr(),
            tone: PlaySpotStatusTone.neutral,
          ),
        ],
      ),
    );
  }

  String _shortCode(String bookingId) {
    final trimmed = bookingId.trim().toUpperCase();
    if (trimmed.isEmpty) return '';
    final short = trimmed.length >= 6 ? trimmed.substring(0, 6) : trimmed;
    return '#$short';
  }
}
