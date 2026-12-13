import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/art_core/widgets/shimmer/base_shimmer.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/room_card_presentation.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/room_rate_presentation.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/kazmo_room_card.dart';
import 'package:playspot/features/lounge_details/presentation/widgets/lounge_section_heading.dart';

/// `Rooms and stations` header, category pills and the vertical room list.
class LoungeRoomsSection extends StatelessWidget {
  const LoungeRoomsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.isDateLoading != current.isDateLoading ||
          previous.availabilityLoadFailed != current.availabilityLoadFailed ||
          previous.rooms != current.rooms ||
          previous.selectedRoomIds != current.selectedRoomIds ||
          previous.bookedRoomIds != current.bookedRoomIds ||
          previous.selectedCategory != current.selectedCategory ||
          previous.deviceCategories != current.deviceCategories ||
          previous.discoverySelectionCleared !=
              current.discoverySelectionCleared ||
          previous.selectedSpaceType != current.selectedSpaceType ||
          previous.roomPlayModes != current.roomPlayModes ||
          previous.roomExtraControllers != current.roomExtraControllers ||
          previous.lounge != current.lounge,
      builder: (context, state) {
        final isArabic = context.locale.languageCode == 'ar';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoungeSectionHeading(title: AppStrings.loungeRoomsSection.tr()),
            if (state.deviceCategories.isNotEmpty) ...[
              _CategoryPills(state: state, isArabic: isArabic),
              const SizedBox(height: AppSpacingTokens.s12),
            ],
            if (state.status == LoungeDetailsStatus.loading ||
                state.isDateLoading)
              const _RoomsSkeleton()
            else if (state.availabilityLoadFailed)
              KazmoAlert(
                tone: KazmoAlertTone.warning,
                icon: Icons.cloud_off_rounded,
                body: AppStrings.roomAvailabilityUnavailable.tr(),
                action: _RetryButton(
                  onTap: () => context
                      .read<LoungeDetailsCubit>()
                      .getLoungeDetails(state.lounge?.id ?? ''),
                ),
              )
            else if (state.filteredRooms.isEmpty)
              KazmoAlert(
                tone: KazmoAlertTone.neutral,
                icon: Icons.meeting_room_outlined,
                body: AppStrings.loungeNoMatchingRooms.tr(),
              )
            else
              _RoomsList(
                rooms: state.filteredRooms,
                state: state,
                isArabic: isArabic,
              ),
          ],
        );
      },
    );
  }
}

class _RoomsList extends StatelessWidget {
  final List<RoomModel> rooms;
  final LoungeDetailsState state;
  final bool isArabic;

  const _RoomsList({
    required this.rooms,
    required this.state,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < rooms.length; index++)
          Padding(
            padding: EdgeInsetsDirectional.only(
              bottom: index == rooms.length - 1 ? 0 : AppSpacingTokens.s12,
            ),
            child: _RoomEntry(
              room: rooms[index],
              state: state,
              isArabic: isArabic,
            ),
          ),
      ],
    );
  }
}

class _RoomEntry extends StatelessWidget {
  final RoomModel room;
  final LoungeDetailsState state;
  final bool isArabic;

  const _RoomEntry({
    required this.room,
    required this.state,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final presentation = RoomCardPresentation.fromState(room, state);
    final rate = RoomRatePresentation.fromState(room, state);
    final booked = state.bookedRoomIds.contains(room.id);
    final selectable = presentation.isAvailable && !booked;

    return KazmoRoomCard(
      key: ValueKey(room.id),
      name: room.getName(isArabic),
      subtitle: AppStrings.roomCapacity.tr(
        namedArgs: {'count': '${room.capacity}'},
      ),
      imageUrl: room.images.isEmpty ? null : room.images.first,
      price: rate.effective,
      originalPrice: rate.hasOffer ? rate.original : null,
      statusLabel: presentation.availabilityKey.tr(),
      selected: presentation.isSelected,
      booked: booked,
      selectable: selectable,
      onSelect: selectable
          ? () =>
                context.read<LoungeDetailsCubit>().toggleRoomSelection(room.id)
          : null,
    );
  }
}

class _CategoryPills extends StatelessWidget {
  final LoungeDetailsState state;
  final bool isArabic;

  const _CategoryPills({required this.state, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          PlaySpotFilterPill(
            label: AppStrings.all.tr(),
            selected: state.selectedCategory.isEmpty,
            onTap: () => context.read<LoungeDetailsCubit>().setCategory(''),
          ),
          for (final category in state.deviceCategories) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            PlaySpotFilterPill(
              label: isArabic ? category.nameAr : category.nameEn,
              selected: state.selectedCategory == category.id,
              onTap: () =>
                  context.read<LoungeDetailsCubit>().setCategory(category.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _RetryButton extends StatelessWidget {
  final VoidCallback onTap;

  const _RetryButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppButton(
      variant: AppButtonVariant.ghost,
      size: AppButtonSize.compact,
      content: ButtonContent(label: AppStrings.retry.tr()),
      behavior: ButtonBehavior.tap(onTap: onTap),
    );
  }
}

class _RoomsSkeleton extends StatelessWidget {
  const _RoomsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < 3; index++)
          const Padding(
            padding: EdgeInsetsDirectional.only(bottom: AppSpacingTokens.s12),
            child: BaseShimmer(
              width: double.infinity,
              height: 104,
              borderRadius: AppRadiusTokens.card,
            ),
          ),
      ],
    );
  }
}
