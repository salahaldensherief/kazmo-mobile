import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/theme/play_spot_theme.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import '../../lounge_details_cubit.dart';
import '../../lounge_details_state.dart';
import '../../room_card_presentation.dart';
import 'room_action_area.dart';
import 'room_booked_overlay.dart';
import 'room_header.dart';
import 'room_play_mode_selector.dart';
import 'room_promo_badge.dart';
import 'room_quick_specs.dart';
import 'room_space_type_badge.dart';
import 'room_theme_extension.dart';

class RoomMainContent extends StatelessWidget {
  final RoomModel room;
  final RoomCardPresentation data;
  final bool expanded;

  const RoomMainContent({
    super.key,
    required this.room,
    required this.data,
    required this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final accent = room.archetypeAccent(colors);
    final isArabic = context.locale.languageCode == 'ar';
    final hasOffer = data.hasOffer(room);
    final description = room.getDescription(isArabic);

    final String offerText = () {
      final tag = room.hasActivePromo
          ? room.getPromoTag(isArabic)
          : data.lounge?.getDiscountTitle(isArabic);
      if (tag != null &&
          tag.trim().isNotEmpty &&
          (isArabic || !RegExp(r'[\u0600-\u06FF]').hasMatch(tag))) {
        return tag;
      }
      final pct = room.hasActivePromo && room.promoDiscountValue > 0
          ? room.promoDiscountValue.toInt()
          : (data.lounge?.discountPercentage ?? 0);
      if (pct > 0) {
        return AppStrings.roomDiscountPercent.tr(
          namedArgs: {'percent': pct.toString()},
        );
      }
      return AppStrings.activeOffer.tr();
    }();

    return Stack(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s12,
                  hasOffer ? AppSpacingTokens.s16 : AppSpacingTokens.s12,
                  AppSpacingTokens.s12,
                  AppSpacingTokens.s12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RoomHeader(
                      room: room,
                      isArabic: isArabic,
                      isAvailable: data.isAvailable,
                      isExpanded: expanded,
                      themeColor: accent,
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: description,
                        variant: AppTextVariant.caption,
                        color: colors.inkSecondary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: AppSpacingTokens.s4),
                    RoomSpaceTypeBadge(
                      room: room,
                      isArabic: isArabic,
                      themeColor: accent,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    RoomQuickSpecs(room: room),
                    if (room.hasDistinctPlayModeRates) ...[
                      const SizedBox(height: AppSpacingTokens.s8),
                      BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
                        buildWhen: (prev, curr) =>
                            prev.roomPlayModes[room.id] !=
                            curr.roomPlayModes[room.id],
                        builder: (context, state) => RoomPlayModeSelector(
                          roomId: room.id,
                          mode: state.roomPlayModes[room.id] ?? 'single',
                          color: accent,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            RoomActionArea(
              room: room,
              isAvailable: data.isAvailable,
              isSelected: data.isSelected,
              themeColor: accent,
            ),
          ],
        ),
        if (hasOffer)
          PositionedDirectional(
            top: 0,
            end: 0,
            child: RoomPromoBadge(tag: offerText),
          ),
        if (!data.isAvailable) const RoomBookedOverlay(),
      ],
    );
  }
}
