import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/lounge_details/data/models/room_activity_option.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';

import '../booking_cubit.dart';
import '../booking_state.dart';

/// Activity picker and the play mode the room was booked with.
class BookingActivitySelection extends StatelessWidget {
  final List<RoomModel> rooms;
  final Map<String, String> roomPlayModes;

  const BookingActivitySelection({
    super.key,
    required this.rooms,
    this.roomPlayModes = const {},
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isArabic = context.locale.languageCode == 'ar';
    final roomsWithActivities = rooms
        .where((room) => room.activityOptions.isNotEmpty)
        .toList(growable: false);
    final roomsWithPlayMode = rooms
        .where((room) => room.hasDistinctPlayModeRates)
        .toList(growable: false);
    if (roomsWithActivities.isEmpty && roomsWithPlayMode.isEmpty) {
      return const SizedBox.shrink();
    }

    return BlocBuilder<BookingCubit, BookingState>(
      buildWhen: (previous, current) =>
          previous.roomActivityIds != current.roomActivityIds ||
          previous.playMode != current.playMode ||
          previous.roomPlayModes != current.roomPlayModes ||
          previous.status != current.status,
      builder: (context, state) {
        return PlaySpotSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (roomsWithActivities.isNotEmpty) ...[
                const _ActivityHeader(),
                const SizedBox(height: AppSpacingTokens.s8),
                for (var index = 0; index < roomsWithActivities.length; index++)
                  _ActivityRoomChips(
                    room: roomsWithActivities[index],
                    showRoomName: roomsWithActivities.length > 1,
                    selectedActivityId:
                        state.roomActivityIds[roomsWithActivities[index].id],
                    playMode: rooms.length == 1
                        ? state.playMode
                        : state.modeFor(roomsWithActivities[index].id),
                    enabled: state.status != BookingStatus.loading,
                    isArabic: isArabic,
                  ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: AppStrings.activityBaseRateNote.tr(),
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                ),
                if (roomsWithPlayMode.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: AppSpacingTokens.s8,
                    ),
                    child: Divider(height: 1),
                  ),
              ],
              for (final room in roomsWithPlayMode) ...[
                if (roomsWithPlayMode.length > 1)
                  AppText(
                    text: room.getDisplayTitle(isArabic),
                    variant: AppTextVariant.caption,
                  ),
                _PlayModeRow(
                  playMode: rooms.length == 1
                      ? state.playMode
                      : state.modeFor(room.id),
                  interactive: true,
                  enabled: state.status != BookingStatus.loading,
                  onChanged: (mode) {
                    final cubit = context.read<BookingCubit>();
                    if (rooms.length == 1) {
                      cubit.selectPlayMode(mode);
                    } else {
                      cubit.selectPlayMode(mode, forRoom: room.id);
                    }
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ActivityHeader extends StatelessWidget {
  const _ActivityHeader();

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Row(
      children: [
        Expanded(
          child: AppText(
            text: AppStrings.roomActivity.tr(),
            variant: AppTextVariant.bodyStrong,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        PlaySpotStatusPill(
          label: AppStrings.bookingRequired.tr(),
          tone: PlaySpotStatusTone.accent,
          icon: Icons.tune_rounded,
        ),
      ],
    );
  }
}

class _ActivityRoomChips extends StatelessWidget {
  final RoomModel room;
  final bool showRoomName;
  final String? selectedActivityId;
  final PlayMode playMode;
  final bool enabled;
  final bool isArabic;

  const _ActivityRoomChips({
    required this.room,
    required this.showRoomName,
    required this.selectedActivityId,
    required this.playMode,
    required this.enabled,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final cubit = context.read<BookingCubit>();
    final hasSelection = selectedActivityId?.isNotEmpty ?? false;

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacingTokens.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showRoomName) ...[
            AppText(
              text: room.getDisplayTitle(isArabic),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacingTokens.s4),
          ],
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacingTokens.s8,
            runSpacing: AppSpacingTokens.s8,
            children: [
              PlaySpotFilterPill(
                label: AppStrings.normalRoomBooking.tr(),
                selected: !hasSelection,
                onTap: enabled
                    ? () => cubit.selectRoomActivity(room.id, null)
                    : null,
              ),
              for (final activity in room.activityOptions)
                PlaySpotFilterPill(
                  label: _activityLabel(activity),
                  selected: selectedActivityId == activity.id,
                  onTap: enabled
                      ? () => cubit.selectRoomActivity(room.id, activity.id)
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _activityLabel(RoomActivityOption activity) {
    final rate = playMode == PlayMode.multi
        ? (activity.multiRate ?? activity.singleRate)
        : activity.singleRate;
    if (rate == null || rate <= 0) return activity.displayName;
    return '${activity.displayName} · ${rate.toStringAsFixed(2)} ${AppStrings.egp.tr()}';
  }
}

class _PlayModeRow extends StatelessWidget {
  final PlayMode playMode;
  final bool interactive;
  final bool enabled;
  final ValueChanged<PlayMode> onChanged;

  const _PlayModeRow({
    required this.playMode,
    required this.interactive,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    if (!interactive) {
      final mode = playMode == PlayMode.single
          ? AppStrings.singlePlay.tr()
          : AppStrings.multiPlay.tr();
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacingTokens.s8,
        runSpacing: AppSpacingTokens.s4,
        children: [
          AppText(
            text: AppStrings.playMode.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
          AppText(
            text: mode,
            variant: AppTextVariant.caption,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
          ),
        ],
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacingTokens.s8,
      runSpacing: AppSpacingTokens.s8,
      children: [
        AppText(
          text: AppStrings.playMode.tr(),
          variant: AppTextVariant.caption,
          color: tokens.ink2,
          fontWeight: FontWeight.w600,
        ),
        PlaySpotFilterPill(
          label: AppStrings.singlePlay.tr(),
          selected: playMode == PlayMode.single,
          onTap: enabled ? () => onChanged(PlayMode.single) : null,
        ),
        PlaySpotFilterPill(
          label: AppStrings.multiPlay.tr(),
          selected: playMode == PlayMode.multi,
          onTap: enabled ? () => onChanged(PlayMode.multi) : null,
        ),
      ],
    );
  }
}
