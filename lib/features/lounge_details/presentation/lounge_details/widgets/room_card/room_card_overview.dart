import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';
import '../../room_card_presentation.dart';
import 'room_header.dart';
import 'room_promo_badge.dart';
import 'room_quick_specs.dart';
import 'room_space_type_badge.dart';
import 'room_theme_extension.dart';

class RoomCardOverview extends StatelessWidget {
  final RoomModel room;
  final RoomCardPresentation data;
  final bool expanded;
  const RoomCardOverview({
    super.key,
    required this.room,
    required this.data,
    required this.expanded,
  });

  String _offer(bool arabic) => room.hasActivePromo
      ? room.getPromoTag(arabic) ?? AppStrings.activeOffer.tr()
      : data.lounge?.getDiscountTitle(arabic) ??
            '${AppStrings.discount.tr()} ${data.lounge?.discountPercentage ?? 0}%';

  @override
  Widget build(BuildContext context) {
    final arabic = context.locale.languageCode == 'ar';
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacingTokens.s12,
                  vertical: AppSpacingTokens.s8,
                ),
                decoration: BoxDecoration(
                  color: data.isAvailable
                      ? room.themeColor.withValues(alpha: 0.12)
                      : colors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppRadiusTokens.control),
                ),
                child: AppText(
                  text: data.availabilityKey.tr(),
                  style: TextStyle(
                    color: data.isAvailable ? room.themeColor : colors.ink2,
                  ),
                ),
              ),
              if (data.hasOffer(room)) RoomPromoBadge(tag: _offer(arabic)),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          RoomHeader(
            room: room,
            isArabic: arabic,
            isAvailable: data.isAvailable,
            isExpanded: expanded,
            themeColor: room.themeColor,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          RoomSpaceTypeBadge(
            room: room,
            isArabic: arabic,
            themeColor: room.themeColor,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          RoomQuickSpecs(room: room),
        ],
      ),
    );
  }
}
