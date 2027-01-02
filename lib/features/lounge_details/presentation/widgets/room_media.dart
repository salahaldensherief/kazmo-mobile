import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/widgets/shimmer/base_shimmer.dart';
import 'room_visual.dart';

class RoomMedia extends StatelessWidget {
  final String? imageUrl;

  final RoomVisual visual;
  const RoomMedia({super.key, this.imageUrl, required this.visual});

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    final art = FittedBox(
      fit:
          visual == RoomVisual.vr ||
              visual == RoomVisual.pc ||
              visual == RoomVisual.playstation
          ? BoxFit.cover
          : BoxFit.contain,
      child: ClipRect(
        child: Align(
          widthFactor: .25,
          heightFactor: .25,
          alignment: Alignment(
            (visual.cell % 4) * 2 / 3 - 1,
            (visual.cell ~/ 4) * 2 / 3 - 1,
          ),
          child: Image.asset(
            'assets/images/kazmo_room_atlas.png',
            width: AppComponentTokens.roomArtworkWidth * 4,
            height: AppComponentTokens.roomArtworkWidth * 4,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
    return SizedBox(
      width: double.infinity,
      height: AppComponentTokens.roomBannerHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.zero,
        child: url == null || url.isEmpty
            ? art
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: 840,
                placeholder: (_, url) => const BaseShimmer(
                  width: double.infinity,
                  height: double.infinity,
                  borderRadius: 0,
                ),
                errorWidget: (_, url, error) => art,
              ),
      ),
    );
  }
}
