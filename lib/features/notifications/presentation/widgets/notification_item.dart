import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import '../../data/models/notification_model.dart';

class NotificationItem extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const NotificationItem({
    super.key,
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    final displayTitle = notification.getTitle(lang);
    final displayBody = notification.getBody(lang);
    final isUnread = !notification.isRead;
    final (iconData, iconColor) = _resolveIconAndColor(tokens);
    final relativeTime = _formatRelativeTime(notification.createdAt, lang);

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacingTokens.s8),
      child: PlaySpotSurfaceCard(
        onTap: onTap,
        borderColor: isUnread ? tokens.accentBorder : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isUnread ? tokens.accentSoft : tokens.surfaceSubtle,
                borderRadius: AppRadiusTokens.controlBorderRadius,
              ),
              child: Icon(
                iconData,
                color: isUnread ? tokens.accent : iconColor,
                size: 18,
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppText(
                          text: displayTitle,
                          variant: isUnread
                              ? AppTextVariant.bodyStrong
                              : AppTextVariant.body,
                          color: tokens.ink,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s8),
                      AppText(
                        text: relativeTime,
                        variant: AppTextVariant.overline,
                        color: tokens.inkMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacingTokens.s4),
                  AppText(
                    text: displayBody,
                    variant: AppTextVariant.caption,
                    color: tokens.ink2,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isUnread) ...[
              const SizedBox(width: AppSpacingTokens.s8),
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: AppSpacingTokens.s4,
                ),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: tokens.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatRelativeTime(DateTime createdAt, String lang) {
    final local = createdAt.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inMinutes < 1) return lang == 'ar' ? 'الآن' : 'now';
    if (diff.inMinutes < 60) {
      return lang == 'ar' ? 'منذ ${diff.inMinutes}د' : '${diff.inMinutes}m';
    }
    if (diff.inHours < 24) {
      return lang == 'ar' ? 'منذ ${diff.inHours}س' : '${diff.inHours}h';
    }
    if (diff.inDays < 7) {
      return lang == 'ar' ? 'منذ ${diff.inDays}ي' : '${diff.inDays}d';
    }
    return DateFormat('dd MMM', lang).format(local);
  }

  (IconData, Color) _resolveIconAndColor(AppColorTokens tokens) {
    return switch (notification.type) {
      NotificationType.booking => switch (notification.status) {
        'pending' => (TablerIcons.calendar_time, tokens.warning),
        'upcoming' => (Icons.event_available_rounded, tokens.success),
        'cancelled' => (TablerIcons.calendar_x, tokens.danger),
        _ => (Icons.calendar_today_rounded, tokens.accent),
      },
      NotificationType.offer => (Icons.local_offer_rounded, tokens.accent),
      NotificationType.loyalty => (Icons.stars_rounded, tokens.warning),
      NotificationType.tournament => (
        Icons.emoji_events_rounded,
        tokens.warning,
      ),
      NotificationType.canteen => (Icons.local_cafe_rounded, tokens.accent),
      NotificationType.staff => (TablerIcons.user_check, tokens.success),
      NotificationType.system => (TablerIcons.info_circle, tokens.ink2),
      NotificationType.kyc => (Icons.verified_user_rounded, tokens.accent),
    };
  }
}
