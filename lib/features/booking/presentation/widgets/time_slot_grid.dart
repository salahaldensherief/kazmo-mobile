import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/art_core/widgets/layout/app_bottom_sheet.dart';
import 'package:playspot/art_core/widgets/layout/app_dialog.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';

import '../booking_cubit.dart';
import '../booking_state.dart';
import 'booking_date_time_format.dart';
import 'booking_slot_availability.dart';
import 'booking_waitlist_picker.dart';
import 'time_slot_tile.dart';

enum _TimePeriod {
  all(AppStrings.all),
  morning(AppStrings.morning),
  afternoon(AppStrings.afternoon),
  evening(AppStrings.evening);

  const _TimePeriod(this.labelKey);

  final String labelKey;

  bool matches(TimeOfDay time) => switch (this) {
    _TimePeriod.all => true,
    _TimePeriod.morning => time.hour >= 6 && time.hour < 16,
    _TimePeriod.afternoon => time.hour >= 16 && time.hour < 22,
    _TimePeriod.evening => time.hour >= 22 || time.hour < 6,
  };
}

/// Period filters plus the three-column slot grid, or the day-full empty state.
class TimeSlotGrid extends StatefulWidget {
  final LoungeModel lounge;
  final DateTime? nowInstant;

  const TimeSlotGrid({super.key, required this.lounge, this.nowInstant});

  @override
  State<TimeSlotGrid> createState() => _TimeSlotGridState();
}

class _TimeSlotGridState extends State<TimeSlotGrid> {
  _TimePeriod _period = _TimePeriod.all;
  final Set<String> _waitlistedSlotKeys = {};
  bool _waitlistBusy = false;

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
          previous.selectedDate != current.selectedDate,
      builder: (context, state) {
        if (state.status == BookingStatus.loading &&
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
                subtitle: AppStrings.bookingNoSlotsBody,
                icon: Icons.event_busy_rounded,
                actionLabel: bookedSlots.isEmpty
                    ? null
                    : AppStrings.bookingJoinWaitlist,
                onAction: bookedSlots.isEmpty
                    ? null
                    : () => _openWaitlistPicker(context, bookedSlots),
              ),
            ],
          );
        }

        final periods = _TimePeriod.values
            .where(
              (period) =>
                  period == _TimePeriod.all || slots.any(period.matches),
            )
            .toList(growable: false);
        final activePeriod = periods.contains(_period)
            ? _period
            : _TimePeriod.all;
        final visibleSlots = _visibleSlots(slots, activePeriod);
        final startTime = state.startTime;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            _PeriodFilters(
              periods: periods,
              selected: activePeriod,
              onSelected: (period) => setState(() => _period = period),
            ),
            const SizedBox(height: AppSpacingTokens.s8),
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
                    }
                  },
                );
              },
            ),
            if (startTime != null) ...[
              const SizedBox(height: AppSpacingTokens.s8),
              _SelectedSlotCaption(
                label:
                    '${AppStrings.slotSelected.tr()} · '
                    '${BookingDateTimeFormat.timeOfDay(context, startTime)}',
              ),
            ],
          ],
        );
      },
    );
  }

  List<TimeOfDay> _visibleSlots(List<TimeOfDay> slots, _TimePeriod period) {
    if (period == _TimePeriod.all) return slots;
    final filtered = slots.where(period.matches).toList(growable: false);
    return filtered.isEmpty ? slots : filtered;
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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: AppText(text: key.tr())));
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

class _PeriodFilters extends StatelessWidget {
  final List<_TimePeriod> periods;
  final _TimePeriod selected;
  final ValueChanged<_TimePeriod> onSelected;

  const _PeriodFilters({
    required this.periods,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (periods.length < 2) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < periods.length; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacingTokens.s8),
            PlaySpotFilterPill(
              label: periods[index].labelKey.tr(),
              selected: selected == periods[index],
              onTap: () => onSelected(periods[index]),
            ),
          ],
        ],
      ),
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
            color: tokens.ink2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
