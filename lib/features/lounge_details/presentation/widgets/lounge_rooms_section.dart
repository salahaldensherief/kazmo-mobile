import 'package:kazmo/features/lounge_details/presentation/widgets/room_type_label.dart';
import 'room_visual.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/shimmer/base_shimmer.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/room_card_presentation.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/room_rate_presentation.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/kazmo_room_card.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_section_heading.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/room_details_dialog.dart';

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
        final tokens = AppColorTokens.of(context);
        final availableCount = state.filteredRooms
            .where((room) => !state.bookedRoomIds.contains(room.id))
            .length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoungeSectionHeading(
              title: AppStrings.loungeRoomsSection.tr(),
              trailing: availableCount > 0
                  ? AppText(
                      text: AppStrings.roomsAvailableCount.tr(
                        args: ['$availableCount'],
                      ),
                      variant: AppTextVariant.caption,
                      fontWeight: FontWeight.w600,
                      color: tokens.success,
                    )
                  : null,
            ),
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
    final lounge = state.lounge;
    final slots = state.bookedSlotsByRoom[room.id];
    final nextSlot = booked && slots != null && slots.isNotEmpty
        ? DateFormat('h:mm a', isArabic ? 'ar' : 'en').format(slots.first.start)
        : null;
    final roomType = roomTypeLabel(room);
    final capacityCount =
        room.minCapacity > 0 && room.minCapacity < room.capacity
        ? '${room.minCapacity}–${room.capacity}'
        : '${room.capacity}';
    final capacityText = AppStrings.roomCapacity.tr(
      namedArgs: {'count': capacityCount},
    );
    final visual = RoomVisual.resolve(
      room,
      state.selectedActivityForRoom(room),
    );
    final name = room.getName(isArabic);
    final equipment = room.equipmentSummary ?? visual.labelKey?.tr();
    final subtitle = [
      if (equipment != null &&
          !name.toLowerCase().contains(equipment.toLowerCase()) &&
          !name.toLowerCase().contains(visual.name.toLowerCase()))
        equipment,
      if (roomType.isNotEmpty &&
          !name.toLowerCase().contains(roomType.toLowerCase()))
        roomType,
      if (room.capacity > 0) capacityText,
    ].join(' · ');
    final description = room.getDescription(isArabic);
    final currentPlayMode = state.roomPlayModes[room.id] ?? 'single';
    final openTimeRate = room.openTimeRateFor(
      playMode: currentPlayMode,
      activityId: state.selectedActivityForRoom(room),
    );
    final openTimeLabel = room.openTimeEnabled
        ? (openTimeRate != null
              ? '${AppStrings.openTimeDuration.tr()} · ${openTimeRate.toStringAsFixed(2)} ${AppStrings.egp.tr()}/${AppStrings.hourUnit.tr()}'
              : AppStrings.openTimeDuration.tr())
        : null;
    final showPlayMode =
        room.hasDistinctPlayModeRates && presentation.isSelected;

    return KazmoRoomCard(
      key: ValueKey(room.id),
      visual: visual,
      name: name,
      subtitle: subtitle,
      description: description.isNotEmpty ? description : null,
      openTimeLabel: openTimeLabel,
      playMode: showPlayMode ? currentPlayMode : null,
      onPlayModeChanged: showPlayMode
          ? (mode) => context.read<LoungeDetailsCubit>().setRoomPlayMode(
              room.id,
              mode,
            )
          : null,
      imageUrl: room.images.isEmpty ? null : room.images.first,
      price: rate.effective,
      isStartingPrice: rate.isStartingPrice,
      screenSize: room.screenSize.trim(),
      controllers: room.controllersCount,
      originalPrice: rate.hasOffer ? rate.original : null,
      statusLabel: presentation.availabilityKey.tr(),
      nextSlotLabel: nextSlot,
      selected: presentation.isSelected,
      booked: booked,
      selectable: selectable,
      onTap: lounge == null
          ? null
          : () => RoomDetailsDialog.show(
              context,
              lounge: lounge,
              room: room,
              cubit: context.read<LoungeDetailsCubit>(),
            ),
      onSelect: selectable
          ? () {
              final cubit = context.read<LoungeDetailsCubit>();
              if (LoungeDetailsCubit.wouldExceedRoomLimit(
                cubit.state.selectedRoomIds,
                room.id,
              )) {
                GameHudToast.show(
                  context,
                  AppStrings.maxRoomsLimitReached.tr(),
                  type: ToastType.warning,
                );
                return;
              }
              cubit.toggleRoomSelection(room.id);
            }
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
