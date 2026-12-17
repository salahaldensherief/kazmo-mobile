import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_hero_overlay_button.dart';
import 'package:playspot/features/favorites/presentation/favorites_cubit.dart';
import 'package:playspot/features/favorites/presentation/favorites_state.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/lounge_share.dart';

/// 210 px room photo hero with the back, share and favourite actions plus the
/// photo-count and availability pills.
class RoomDetailsHero extends StatelessWidget {
  static const double height = 210;

  final LoungeModel lounge;
  final RoomModel room;

  const RoomDetailsHero({super.key, required this.lounge, required this.room});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final images = room.images.isNotEmpty ? room.images : lounge.galleryImages;
    final photoCount = images.length;
    final topInset = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: height + topInset,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _RoomPhoto(
            imageUrl: photoCount == 0 ? null : images.first,
            tokens: tokens,
          ),
          const _HeroScrim(),
          PositionedDirectional(
            top: topInset + AppSpacingTokens.s12,
            start: AppSpacingTokens.s12,
            end: AppSpacingTokens.s12,
            child: Row(
              children: [
                KazmoHeroOverlayButton(
                  icon: Icons.arrow_back_rounded,
                  semanticLabel: MaterialLocalizations.of(
                    context,
                  ).backButtonTooltip,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const Spacer(),
                KazmoHeroOverlayButton(
                  icon: Icons.share_outlined,
                  semanticLabel: AppStrings.shareLink.tr(),
                  onTap: () => unawaited(shareLounge(lounge)),
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                _RoomFavoriteButton(loungeId: lounge.id),
              ],
            ),
          ),
          PositionedDirectional(
            start: AppSpacingTokens.s16,
            end: AppSpacingTokens.s16,
            bottom: AppSpacingTokens.s12,
            child: Row(
              children: [
                if (photoCount > 0)
                  PlaySpotStatusPill(
                    label: '1 / $photoCount ${AppStrings.roomPhotos.tr()}',
                    tone: PlaySpotStatusTone.darkSoft,
                    icon: Icons.photo_library_outlined,
                  ),
                const Spacer(),
                PlaySpotStatusPill(
                  label:
                      (room.isEnabledForBooking
                              ? AppStrings.roomAvailable
                              : AppStrings.roomBusy)
                          .tr(),
                  tone: room.isEnabledForBooking
                      ? PlaySpotStatusTone.success
                      : PlaySpotStatusTone.darkSoft,
                  icon: room.isEnabledForBooking
                      ? Icons.check_rounded
                      : Icons.schedule_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomFavoriteButton extends StatelessWidget {
  final String loungeId;

  const _RoomFavoriteButton({required this.loungeId});

  @override
  Widget build(BuildContext context) {
    final favoritesCubit = context.read<FavoritesCubit?>();
    if (favoritesCubit == null) {
      return KazmoHeroOverlayButton(
        icon: Icons.favorite_border_rounded,
        semanticLabel: AppStrings.favorite.tr(),
        onTap: null,
      );
    }
    return BlocSelector<FavoritesCubit, FavoritesState, bool>(
      bloc: favoritesCubit,
      selector: (state) => state.favoriteIds.contains(loungeId),
      builder: (context, isFavorite) => KazmoHeroOverlayButton(
        icon: isFavorite
            ? Icons.favorite_rounded
            : Icons.favorite_border_rounded,
        semanticLabel: AppStrings.favorite.tr(),
        onTap: () => favoritesCubit.toggleFavorite(loungeId),
      ),
    );
  }
}

class _RoomPhoto extends StatelessWidget {
  final String? imageUrl;
  final AppColorTokens tokens;

  const _RoomPhoto({required this.tokens, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null) return _fallback();
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      memCacheWidth: 960,
      fadeInDuration: const Duration(milliseconds: 120),
      placeholder: (context, value) => _fallback(),
      errorWidget: (context, value, error) => _fallback(),
    );
  }

  Widget _fallback() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [tokens.surfaceRaised, tokens.live],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.chair_alt_rounded,
          size: 40,
          color: Colors.white.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}

class _HeroScrim extends StatelessWidget {
  const _HeroScrim();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.5, 1],
          colors: [
            Colors.black.withValues(alpha: 0.16),
            Colors.black.withValues(alpha: 0.08),
            Colors.black.withValues(alpha: 0.82),
          ],
        ),
      ),
    );
  }
}
