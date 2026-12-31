import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../theme/app_artwork_palette.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../text/app_text.dart';

enum KazmoAvatarTone { accent, soft, purple, photo }

/// Circular KAZMO avatar with initials and an optional photo fallback.
class KazmoAvatar extends StatelessWidget {
  final double size;
  final String initials;
  final KazmoAvatarTone tone;
  final String? imageUrl;
  final ImageProvider? imageProvider;
  final Widget? badge;

  const KazmoAvatar({
    super.key,
    this.size = 44,
    this.initials = '',
    this.tone = KazmoAvatarTone.accent,
    this.imageUrl,
    this.imageProvider,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final background = switch (tone) {
      KazmoAvatarTone.accent => tokens.accent,
      KazmoAvatarTone.soft => tokens.accentSoft,
      KazmoAvatarTone.purple => null,
      KazmoAvatarTone.photo => tokens.accentSoft,
    };
    final foreground = switch (tone) {
      KazmoAvatarTone.accent => tokens.onAccent,
      KazmoAvatarTone.soft => tokens.accent,
      KazmoAvatarTone.purple => tokens.onAccent,
      KazmoAvatarTone.photo => tokens.accent,
    };
    final fontSize = size >= 92
        ? 30.0
        : size >= 68
        ? 24.0
        : size >= 58
        ? 20.0
        : size >= 44
        ? 16.0
        : size >= 36
        ? 13.0
        : 12.0;
    final fallbackBox = DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        gradient: tone == KazmoAvatarTone.purple
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: AppArtworkPalette.avatarGradient,
              )
            : null,
      ),
      child: Center(
        child: AppText(
          text: initials,
          maxLines: 1,
          overflow: TextOverflow.clip,
          fontFamily: AppTypographyTokens.uiFontFamily,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );

    final trimmedUrl = imageUrl?.trim();
    final provider = imageProvider;
    final Widget content;
    if (provider != null) {
      content = Image(
        image: provider,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallbackBox,
      );
    } else if (trimmedUrl != null && trimmedUrl.isNotEmpty) {
      content = CachedNetworkImage(
        imageUrl: trimmedUrl,
        fit: BoxFit.cover,
        memCacheWidth: (size * 3).round().clamp(96, 512),
        fadeInDuration: const Duration(milliseconds: 120),
        placeholder: (context, url) => fallbackBox,
        errorWidget: (context, url, error) => fallbackBox,
      );
    } else {
      content = fallbackBox;
    }

    final avatar = ClipOval(
      child: SizedBox(width: size, height: size, child: content),
    );

    final resolvedBadge = badge;
    if (resolvedBadge == null) return avatar;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        PositionedDirectional(bottom: 0, end: 0, child: resolvedBadge),
      ],
    );
  }
}
