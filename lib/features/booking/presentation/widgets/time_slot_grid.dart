import 'booking_header.dart';
import 'dart:async';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:kazmo/art_core/widgets/layout/app_bottom_sheet.dart';
import 'package:kazmo/art_core/widgets/layout/app_dialog.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';

import '../booking_cubit.dart';
import '../booking_state.dart';
import 'booking_date_time_format.dart';
import 'booking_slot_availability.dart';
import 'booking_waitlist_picker.dart';
import 'time_slot_tile.dart';

/// Period filters plus the three-column slot grid, or the day-full empty state.
class TimeSlotGrid extends StatefulWidget {
  final LoungeModel lounge;
  final DateTime? nowInstant;
  final bool focusSelection;
  final bool multiRoom;
  final VoidCallback? onEditRooms;

  const TimeSlotGrid({
    super.key,
    required this.lounge,
    this.nowInstant,
    this.focusSelection = false,
    this.multiRoom = false,
    this.onEditRooms,
  });

  @override
  State<TimeSlotGrid> createState() => _TimeSlotGridState();
}

class _TimeSlotGridState extends State<TimeSlotGrid> {
  static const _groupSize = 12;
  (DateTime, TimeOfDay)? _group;
  final Set<String> _waitlistedSlotKeys = {};
  bool _waitlistBusy = false;
  bool _expanded = false;

  String _slotKey(DateTime date, TimeOfDay slot) =>
      '${date.year}-${date.month}-${date.day}_${slot.hour}:${slot.minute}';

  void _updateWaitlist(VoidCallback change) {
    if (mounted) setState(change);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BookingCubit, BookingState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.bookedTimeSlots != current.bookedTimeSlots ||
          previous.slotPrices != current.slotPrices ||
          previous.startTime != current.startTime ||
          previous.durationMinutes != current.durationMinutes ||
          previous.isOpenTime != current.isOpenTime ||
          previous.selectedDate != current.selectedDate,
      builder: (context, state) {
        if (state.status == BookingStatus.loading &&
            state.startTime == null &&
            state.slotPrices.isEmpty &&
            state.bookedTimeSlots.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacingTokens.s12),
            child: KazmoSkeleton(variant: KazmoSkeletonVariant.list, rows: 2),
          );
        }

        final slots = BookingSlotAvailability.visibleSlots(
          state,
          widget.lounge,
          nowInstant: widget.nowInstant,
        );
        final bookableSlots = BookingSlotAvailability.futureSlots(
          state,
          widget.lounge,
          nowInstant: widget.nowInstant,
        );
        final bookedSlots = bookableSlots
            .where((slot) => BookingSlotAvailability.isBooked(state, slot))
            .toList(growable: false);
        final availableCount = bookableSlots.length - bookedSlots.length;
        final hasLeadTimeBlockedSlots = slots.any(
          (slot) => BookingSlotAvailability.isLeadTimeBlocked(
            state,
            widget.lounge,
            slot,
            nowInstant: widget.nowInstant,
          ),
        );
        final noSlots =
            slots.isEmpty || (availableCount == 0 && !hasLeadTimeBlockedSlots);

        if (noSlots) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeader(availableCount: 0),
              const SizedBox(height: AppSpacingTokens.s8),
              KazmoEmptyState(
                title: AppStrings.bookingNoSlotsTitle,
                subtitle: widget.multiRoom
                    ? AppStrings.commonEmpty
                    : AppStrings.bookingNoSlotsBody,
                icon: Icons.event_busy_rounded,
                actionLabel: widget.multiRoom
                    ? AppStrings.changeBookingDay
                    : bookedSlots.isEmpty
                    ? null
                    : AppStrings.bookingJoinWaitlist,
                onAction: widget.multiRoom
                    ? () => BookingHeader.pickDay(context)
                    : bookedSlots.isEmpty
                    ? null
                    : () => _openWaitlistPicker(context, bookedSlots),
              ),
              if (widget.multiRoom)
                AppButton(
                  variant: AppButtonVariant.secondary,
                  content: ButtonContent(
                    label: AppStrings.editBookingRooms.tr(),
                  ),
                  behavior: ButtonBehavior.tap(
                    onTap:
                        widget.onEditRooms ??
                        () => Navigator.of(context).maybePop(),
                  ),
                ),
            ],
          );
        }

        final startTime = state.startTime;
        final selectedRange = startTime == null
            ? ''
            : state.isOpenTime
            ? BookingDateTimeFormat.timeOfDay(context, startTime)
            : BookingDateTimeFormat.range(
                context,
                startTime,
                state.durationMinutes,
              );
        final selectedIndex =
            widget.focusSelection &&
                startTime != null &&
                bookableSlots.contains(startTime) &&
                !BookingSlotAvailability.isBooked(state, startTime)
            ? slots.indexOf(startTime)
            : -1;
        const nearbyCount = 6;
        final canFocus = selectedIndex >= 0 && slots.length > nearbyCount;
        final focused = canFocus && !_expanded;
        final first = focused
            ? (selectedIndex - 2).clamp(0, slots.length - nearbyCount)
            : 0;
        final firstAvailable = slots.indexWhere(
          (slot) =>
              bookableSlots.contains(slot) &&
              !BookingSlotAvailability.isBooked(state, slot),
        );
        final chosen = _group;
        final requested = chosen != null && chosen.$1 == state.selectedDate
            ? slots.indexOf(chosen.$2)
            : -1;
        final anchor = requested >= 0
            ? requested
            : selectedIndex >= 0
            ? selectedIndex
            : firstAvailable < 0
            ? 0
            : firstAvailable;
        final groupStart = anchor ~/ _groupSize * _groupSize;
        final visibleSlots = focused
            ? slots.sublist(first, first + nearbyCount)
            : slots.skip(groupStart).take(_groupSize).toList(growable: false);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (focused && startTime != null)
              _SelectedSlotCaption(
                label: '${AppStrings.slotSelected.tr()} · $selectedRange',
              )
            else
              _SectionHeader(availableCount: availableCount),
            if (hasLeadTimeBlockedSlots) ...[
              const SizedBox(height: AppSpacingTokens.s8),
              KazmoAlert(
                tone: KazmoAlertTone.warning,
                icon: Icons.schedule_rounded,
                body: AppStrings.bookingLeadTimeCutoffNotice.tr(),
              ),
            ],
            const SizedBox(height: AppSpacingTokens.s8),
            if (!focused && slots.length > _groupSize) ...[
              Wrap(
                spacing: AppSpacingTokens.s8,
                runSpacing: AppSpacingTokens.s4,
                children: [
                  for (var i = 0; i < slots.length; i += _groupSize)
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: PlaySpotFilterPill(
                        label: _groupLabel(context, slots, i),
                        selected: i == groupStart,
                        onTap: () => setState(
                          () => _group = (state.selectedDate, slots[i]),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s8),
            ],
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleSlots.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: AppSpacingTokens.s8,
                mainAxisSpacing: AppSpacingTokens.s8,
                mainAxisExtent: AppComponentTokens.minHitTarget,
              ),
              itemBuilder: (context, index) {
                final slot = visibleSlots[index];
                final leadTimeBlocked =
                    BookingSlotAvailability.isLeadTimeBlocked(
                      state,
                      widget.lounge,
                      slot,
                      nowInstant: widget.nowInstant,
                    );
                final booked =
                    !leadTimeBlocked &&
                    BookingSlotAvailability.isBooked(state, slot);
                final selected =
                    !leadTimeBlocked &&
                    startTime != null &&
                    BookingSlotAvailability.isSameSlot(startTime, slot);
                final inRange =
                    !leadTimeBlocked &&
                    !selected &&
                    BookingSlotAvailability.isWithinSelection(
                      state,
                      widget.lounge,
                      slot,
                    );
                final key = _slotKey(state.selectedDate, slot);

                return TimeSlotTile(
                  key: ValueKey(key),
                  label: BookingDateTimeFormat.timeOfDay(context, slot),
                  selected: selected,
                  inRange: inRange,
                  booked: booked,
                  disabled: leadTimeBlocked,
                  disabledReason: leadTimeBlocked
                      ? AppStrings.bookingLeadTimeTooShort.tr()
                      : null,
                  waitlisted: _waitlistedSlotKeys.contains(key),
                  onTap: () {
                    if (leadTimeBlocked) {
                      GameHudToast.show(
                        context,
                        AppStrings.bookingLeadTimeTooShort.tr(),
                        type: ToastType.warning,
                      );
                      return;
                    }
                    if (booked) {
                      _requestWaitlist(context, slot);
                    } else {
                      context.read<BookingCubit>().selectStartTime(slot);
                      if (widget.focusSelection &&
                          mounted &&
                          context.read<BookingCubit>().state.startTime ==
                              slot) {
                        setState(() {
                          _expanded = false;
                          _group = null;
                        });
                      }
                    }
                  },
                );
              },
            ),
            if (canFocus) ...[
              const SizedBox(height: AppSpacingTokens.s8),
              AppButton(
                variant: AppButtonVariant.secondary,
                block: true,
                content: ButtonContent(
                  label:
                      (focused
                              ? AppStrings.bookingAllTimes
                              : AppStrings.bookingNearTime)
                          .tr(),
                  icon: Icon(
                    focused
                        ? Icons.expand_more_rounded
                        : Icons.expand_less_rounded,
                  ),
                ),
                behavior: ButtonBehavior.tap(
                  onTap: () => setState(() {
                    _expanded = focused;
                    _group = null;
                  }),
                ),
              ),
            ],
            if (!focused && startTime != null) ...[
              const SizedBox(height: AppSpacingTokens.s8),
              _SelectedSlotCaption(
                label:
                    '${AppStrings.slotSelected.tr()} · '
                    '$selectedRange',
              ),
            ],
          ],
        );
      },
    );
  }

  String _groupLabel(BuildContext context, List<TimeOfDay> slots, int index) {
    final end = (index + _groupSize - 1).clamp(index, slots.length - 1);
    final start = BookingDateTimeFormat.timeOfDay(context, slots[index]);
    return index == end
        ? start
        : '$start – ${BookingDateTimeFormat.timeOfDay(context, slots[end])}';
  }

  Future<void> _openWaitlistPicker(
    BuildContext context,
    List<TimeOfDay> slots,
  ) async {
    if (slots.isEmpty || _waitlistBusy) return;
    final selected = await AppBottomSheet.show<TimeOfDay>(
      context: context,
      child: BookingWaitlistPicker(slots: slots),
    );
    if (!context.mounted || selected == null) return;
    await _requestWaitlist(context, selected);
  }

  Future<void> _requestWaitlist(BuildContext context, TimeOfDay slot) async {
    if (_waitlistBusy) return;
    _waitlistBusy = true;
    try {
      final cubit = context.read<BookingCubit>();
      final (loaded, activeId) = await cubit.activeWaitlistRequest(slot);
      if (!mounted) return;
      if (!loaded) {
        _showWaitlistMessage(AppStrings.waitlistFailed);
        return;
      }
      final titleKey = activeId == null
          ? AppStrings.waitlistNotify
          : AppStrings.waitlistCancel;
      final descriptionKey = activeId == null
          ? AppStrings.waitlistExplain
          : AppStrings.waitlistCancelExplain;

      unawaited(
        AppDialog.show(
          context,
          type: AppDialogType.confirm,
          title: titleKey,
          description: descriptionKey,
          confirmText: titleKey,
          cancelText: AppStrings.cancel,
          onConfirm: () {
            unawaited(_executeWaitlistAction(cubit, slot, activeId));
          },
        ),
      );
    } finally {
      _waitlistBusy = false;
    }
  }

  Future<void> _executeWaitlistAction(
    BookingCubit cubit,
    TimeOfDay slot,
    String? activeId,
  ) async {
    if (_waitlistBusy) return;
    _waitlistBusy = true;
    try {
      final messageKey = activeId == null
          ? await cubit.joinWaitlist(slot)
          : await cubit.cancelWaitlist(activeId);
      if (!mounted) return;
      final key = _slotKey(cubit.state.selectedDate, slot);
      if (messageKey == 'waitlistJoined') {
        _updateWaitlist(() => _waitlistedSlotKeys.add(key));
      } else if (messageKey == 'waitlistCancelled') {
        _updateWaitlist(() => _waitlistedSlotKeys.remove(key));
      }
      _showWaitlistMessage(messageKey);
    } finally {
      _waitlistBusy = false;
    }
  }

  void _showWaitlistMessage(String key) {
    if (!mounted) return;
    GameHudToast.show(
      context,
      key.tr(),
      type: key == AppStrings.waitlistFailed ? ToastType.error : ToastType.info,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final int availableCount;

  const _SectionHeader({required this.availableCount});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Row(
      children: [
        Expanded(
          child: AppText(
            text: AppStrings.selectTime.tr(),
            variant: AppTextVariant.bodyStrong,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        if (availableCount > 0)
          AppText(
            text: AppStrings.bookingSlotsOpen.tr(
              args: [availableCount.toString()],
            ),
            variant: AppTextVariant.caption,
            fontWeight: FontWeight.w600,
            color: tokens.success,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}

class _SelectedSlotCaption extends StatelessWidget {
  final String label;

  const _SelectedSlotCaption({required this.label});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Row(
      children: [
        Icon(Icons.check_circle_rounded, size: 16, color: tokens.success),
        const SizedBox(width: AppSpacingTokens.s4),
        Expanded(
          child: AppText(
            text: label,
            variant: AppTextVariant.caption,
            color: tokens.success,
          ),
        ),
      ],
    );
  }
}
