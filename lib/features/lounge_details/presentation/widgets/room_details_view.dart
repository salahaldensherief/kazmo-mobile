import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/room_rate_presentation.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/lounge_amenities.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/lounge_section_heading.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/room_details_footer_bar.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/room_details_hero.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/room_players_card.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/room_summary_card.dart';

/// Room details page composition: hero, identity card, play mode, players and
/// the sticky room-selection footer.
class RoomDetailsView extends StatelessWidget {
  static const double bottomClearance = 108;

  final LoungeModel lounge;
  final RoomModel room;
  final VoidCallback onSelectRoom;

  const RoomDetailsView({
    super.key,
    required this.lounge,
    required this.room,
    required this.onSelectRoom,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (previous, current) =>
          previous.roomPlayModes != current.roomPlayModes ||
          previous.roomExtraControllers != current.roomExtraControllers ||
          previous.selectedRoomIds != current.selectedRoomIds ||
          previous.bookedRoomIds != current.bookedRoomIds ||
          previous.bookedSlotsByRoom != current.bookedSlotsByRoom ||
          previous.lounge != current.lounge,
      builder: (context, state) {
        final isArabic = context.locale.languageCode == 'ar';
        final rate = RoomRatePresentation.fromState(room, state);
        final mode = state.roomPlayModes[room.id] ?? 'single';
        final controllers = state.roomExtraControllers[room.id] ?? 0;
        final booked = state.bookedRoomIds.contains(room.id);
        final features = room
            .getFeatures(isArabic)
            .take(8)
            .toList(growable: false);
        final slots = state.bookedSlotsByRoom[room.id];
        final nextSlot = booked && slots != null && slots.isNotEmpty
            ? DateFormat('HH:mm', 'en').format(slots.first.start)
            : null;
        final showPlayMode =
            room.supportsPlayModePricing ||
            room.hourlyRateMulti != room.hourlyRateSingle;

        final sections = <Widget>[
          RoomSummaryCard(
            room: room,
            isArabic: isArabic,
            price: rate.effective,
            originalPrice: rate.hasOffer ? rate.original : null,
          ),
          if (showPlayMode) ...[
            LoungeSectionHeading(title: AppStrings.playMode.tr()),
            KazmoSegmentedControl(
              labels: [AppStrings.singlePlay.tr(), AppStrings.multiPlay.tr()],
              selectedIndex: mode == 'multi' ? 1 : 0,
              onChanged: (index) => context
                  .read<LoungeDetailsCubit>()
                  .setRoomPlayMode(room.id, index == 1 ? 'multi' : 'single'),
            ),
          ],
          RoomPlayersCard(
            room: room,
            extraControllers: controllers,
            onControllersDelta: (delta) => context
                .read<LoungeDetailsCubit>()
                .updateRoomExtraControllers(room.id, delta),
          ),
          if (features.isNotEmpty) ...[
            LoungeSectionHeading(title: AppStrings.roomIncluded.tr()),
            LoungeAmenities(amenities: features, leadingCheck: true),
          ],
          PlaySpotSurfaceCard(
            tone: PlaySpotCardTone.subtle,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacingTokens.s4),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: tokens.accent,
                  ),
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                Expanded(
                  child: AppText(
                    text: AppStrings.roomPriceDisclaimer.tr(),
                    variant: AppTextVariant.caption,
                    color: tokens.ink2,
                  ),
                ),
              ],
            ),
          ),
        ];

        return Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: RoomDetailsHero(lounge: lounge, room: room),
                ),
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacingTokens.s16,
                    AppSpacingTokens.s16,
                    AppSpacingTokens.s16,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (
                          var index = 0;
                          index < sections.length;
                          index++
                        ) ...[
                          if (index > 0)
                            const SizedBox(height: AppSpacingTokens.s16),
                          sections[index],
                        ],
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: bottomClearance),
                ),
              ],
            ),
            RoomDetailsFooterBar(
              price: rate.effective,
              originalPrice: rate.hasOffer ? rate.original : null,
              booked: booked,
              nextSlotLabel: nextSlot,
              onSelect: onSelectRoom,
            ),
          ],
        );
      },
    );
  }
}
