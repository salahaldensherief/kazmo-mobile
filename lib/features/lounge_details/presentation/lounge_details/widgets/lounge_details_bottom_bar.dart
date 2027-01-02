import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/layout/sticky_bottom_bar.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';

import '../lounge_booking_selection.dart';
import '../lounge_details_cubit.dart';
import '../lounge_details_state.dart';
import '../room_rate_presentation.dart';
import 'booking_canteen_panel.dart';

/// Sticky booking footer: live selected room + extras price summary plus the
/// continue action.
class LoungeDetailsBottomBar extends StatefulWidget {
  /// A bounded panel replaces the inline footer while the menu is open.
  final double? panelHeight;
  final LoungeModel lounge;
  final ValueListenable<int>? openMenuSignal;
  final bool showSecondaryExtrasButton;
  final bool autoPromptExtrasOnContinue;

  const LoungeDetailsBottomBar({
    super.key,
    required this.lounge,
    this.panelHeight,
    this.openMenuSignal,
    this.showSecondaryExtrasButton = true,
    this.autoPromptExtrasOnContinue = false,
  });

  @override
  State<LoungeDetailsBottomBar> createState() => _LoungeDetailsBottomBarState();
}

class _LoungeDetailsBottomBarState extends State<LoungeDetailsBottomBar> {
  bool _checkingMenu = false;
  bool _bookingRouteOpen = false;

  Future<void> _openBooking() async {
    if (!mounted ||
        _bookingRouteOpen ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    final state = context.read<LoungeDetailsCubit>().state;
    final params = LoungeBookingSelection(
      state,
      state.lounge ?? widget.lounge,
    ).params;
    if (params == null) return;
    _bookingRouteOpen = true;
    try {
      var next = params;
      while (mounted) {
        final result = await context.pushNamed<Object?>(
          RouterKeys.booking,
          extra: next,
        );
        if (!mounted ||
            result
                is! ({
                  String? removeId,
                  DateTime date,
                  Map<String, String> modes,
                })) {
          return;
        }
        final cubit = context.read<LoungeDetailsCubit>();
        for (final entry in result.modes.entries) {
          if (cubit.state.selectedRoomIds.contains(entry.key)) {
            cubit.setRoomPlayMode(entry.key, entry.value);
          }
        }
        final id = result.removeId;
        if (id != null && cubit.state.selectedRoomIds.contains(id)) {
          cubit.toggleRoomSelection(id);
        }
        if (!DateUtils.isSameDay(result.date, cubit.state.selectedDate)) {
          await cubit.selectDate(result.date);
          if (!mounted ||
              cubit.isClosed ||
              !DateUtils.isSameDay(result.date, cubit.state.selectedDate) ||
              ModalRoute.of(context)?.isCurrent == false) {
            return;
          }
        }
        if (id == null) return;
        final updated = LoungeBookingSelection(
          cubit.state,
          cubit.state.lounge ?? widget.lounge,
        ).params;
        if (updated == null) return;
        next = updated;
      }
    } finally {
      _bookingRouteOpen = false;
    }
  }

  bool _menuOpen = false;
  bool _menuContinueMode = false;

  @override
  void initState() {
    super.initState();
    widget.openMenuSignal?.addListener(_onOpenMenuSignal);
  }

  @override
  void didUpdateWidget(covariant LoungeDetailsBottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openMenuSignal != widget.openMenuSignal) {
      oldWidget.openMenuSignal?.removeListener(_onOpenMenuSignal);
      widget.openMenuSignal?.addListener(_onOpenMenuSignal);
    }
  }

  @override
  void dispose() {
    widget.openMenuSignal?.removeListener(_onOpenMenuSignal);
    super.dispose();
  }

  void _onOpenMenuSignal() {
    if (!mounted || _menuOpen || _checkingMenu) return;
    unawaited(_openFullMenuDirectly(context));
  }

  void _closeMenu(bool keepExtras) {
    if (!keepExtras) context.read<LoungeDetailsCubit>().clearSelectedExtras();
    setState(() {
      _menuOpen = false;
      _menuContinueMode = false;
    });
  }

  void _continueFromMenu() {
    setState(() {
      _menuOpen = false;
      _menuContinueMode = false;
    });
    unawaited(_openBooking());
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
        buildWhen: (a, b) =>
            a.selectedRoomIds != b.selectedRoomIds ||
            a.roomExtras != b.roomExtras ||
            a.roomPlayModes != b.roomPlayModes ||
            a.selectedCategory != b.selectedCategory ||
            a.discoverySelectionCleared != b.discoverySelectionCleared ||
            a.rooms != b.rooms ||
            a.extras != b.extras ||
            a.lounge != b.lounge ||
            a.operatingStatus != b.operatingStatus ||
            a.isDateLoading != b.isDateLoading ||
            a.status != b.status ||
            a.availabilityLoadFailed != b.availabilityLoadFailed ||
            a.bookedRoomIds != b.bookedRoomIds,
        builder: (context, state) {
          if (_menuOpen) {
            final panel = PopScope<Object?>(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop && mounted) _closeMenu(true);
              },
              child: BlockSemantics(
                child: BookingCanteenPanel(
                  onClose: _closeMenu,
                  onContinue: _menuContinueMode ? _continueFromMenu : null,
                ),
              ),
            );
            final height = widget.panelHeight;
            return height == null
                ? Positioned.fill(child: panel)
                : SizedBox(height: height, child: panel);
          }
          final tokens = AppColorTokens.of(context);
          final lounge = state.lounge ?? widget.lounge;
          final selection = LoungeBookingSelection(state, lounge);
          final isActive = selection.isEnabled && !_checkingMenu;
          final availableExtras = state.extras
              .where((extra) => extra.isAvailable)
              .toList();
          final selectedExtrasCount = state.extraCount;
          final selectedExtrasTotal = state.extrasTotal;
          final extrasLabel = selectedExtrasCount > 0
              ? '${AppStrings.extras.tr()} ($selectedExtrasCount)'
              : AppStrings.extras.tr();

          final isArabic = context.locale.languageCode == 'ar';
          final selectedHeader = state.selectedRooms.isEmpty
              ? null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final room in state.selectedRooms)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                end: AppSpacingTokens.s8,
                              ),
                              child: InputChip(
                                label: AppText(
                                  text: room.getName(isArabic),
                                  variant: AppTextVariant.label,
                                ),
                                deleteButtonTooltipMessage: AppStrings
                                    .removeSelectedRoom
                                    .tr(args: [room.getName(isArabic)]),
                                onDeleted: () => context
                                    .read<LoungeDetailsCubit>()
                                    .toggleRoomSelection(room.id),
                              ),
                            ),
                          if (state.selectedRooms.length == 1 &&
                              state.rooms.length > 1)
                            AppText(
                              text: AppStrings.roomHint.tr(),
                              variant: AppTextVariant.caption,
                              color: tokens.accentText,
                            ),
                        ],
                      ),
                    ),
                  ],
                );

          return KazmoFooterBar(
            overlay: widget.panelHeight == null,
            header: selectedHeader,
            summary: _FooterSummary(
              state: state,
              lounge: lounge,
              selectedExtrasCount: selectedExtrasCount,
              selectedExtrasTotal: selectedExtrasTotal,
              tokens: tokens,
            ),
            primaryAction: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppButton(
                  variant: AppButtonVariant.primary,
                  loading: _checkingMenu,
                  content: ButtonContent(
                    label: _label(state, isActive),
                    trailingIcon: isActive && !_checkingMenu
                        ? Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: tokens.onAccent,
                          )
                        : null,
                  ),
                  behavior: ButtonBehavior.tap(
                    isEnabled: isActive,
                    onTap: () => _book(context),
                  ),
                ),
                if (widget.showSecondaryExtrasButton &&
                    isActive &&
                    availableExtras.isNotEmpty) ...[
                  const SizedBox(height: AppSpacingTokens.s8),
                  AppButton(
                    variant: AppButtonVariant.secondary,
                    content: ButtonContent(label: extrasLabel),
                    behavior: ButtonBehavior.tap(
                      onTap: () => _book(context, openMenu: true),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );

  String _label(LoungeDetailsState state, bool isActive) {
    if (_checkingMenu) return AppStrings.bookingCanteenCheckingMenu.tr();
    if (isActive) return AppStrings.continueToBooking.tr();
    final opStatus = state.operatingStatus;
    if (opStatus == null || opStatus.status == 'unavailable') {
      return AppStrings.temporarilyUnavailable.tr();
    }
    if (opStatus.canBookOnline == false &&
        opStatus.canBookOnDate(state.selectedDate) != true &&
        opStatus.status != 'closed') {
      return AppStrings.technicalIssue.tr();
    }
    if (!opStatus.isOpen &&
        opStatus.canBookOnDate(state.selectedDate) != true) {
      return AppStrings.closed.tr();
    }
    if (state.availabilityLoadFailed) {
      return AppStrings.roomAvailabilityUnavailable.tr();
    }
    return AppStrings.selectRoomsPrompt.tr();
  }

  Future<void> _openFullMenuDirectly(BuildContext context) async {
    if (_checkingMenu || _bookingRouteOpen) return;
    final cubit = context.read<LoungeDetailsCubit>();
    final lounge = cubit.state.lounge ?? widget.lounge;
    setState(() => _checkingMenu = true);
    final bool? hasCanteen;
    try {
      hasCanteen = await cubit.refreshBookingCanteen(lounge.id);
    } finally {
      if (mounted) setState(() => _checkingMenu = false);
    }
    if (!context.mounted) return;
    if (hasCanteen == null) {
      GameHudToast.show(
        context,
        AppStrings.canteenRefreshError.tr(),
        type: ToastType.error,
      );
      return;
    }
    if (hasCanteen && mounted) {
      setState(() {
        _menuOpen = true;
        _menuContinueMode = false;
      });
    }
  }

  Future<void> _book(BuildContext context, {bool openMenu = false}) async {
    if (_checkingMenu || _bookingRouteOpen) return;
    final cubit = context.read<LoungeDetailsCubit>();
    final state = cubit.state;
    final lounge = state.lounge ?? widget.lounge;
    if (LoungeBookingSelection(state, lounge).params == null) {
      return;
    }
    final shouldAutoPrompt =
        !openMenu &&
        widget.autoPromptExtrasOnContinue &&
        state.selectedExtras.isEmpty &&
        state.extras.any((extra) => extra.isAvailable);
    if (openMenu || shouldAutoPrompt || state.selectedExtras.isNotEmpty) {
      setState(() => _checkingMenu = true);
      final bool? hasCanteen;
      try {
        hasCanteen = await cubit.refreshBookingCanteen(lounge.id);
      } finally {
        if (mounted) setState(() => _checkingMenu = false);
      }
      if (!context.mounted) return;
      if (hasCanteen == null) {
        GameHudToast.show(
          context,
          AppStrings.canteenRefreshError.tr(),
          type: ToastType.error,
        );
        return;
      }
      if ((openMenu || shouldAutoPrompt) && hasCanteen) {
        if (LoungeBookingSelection(
              cubit.state,
              cubit.state.lounge ?? widget.lounge,
            ).params !=
            null) {
          setState(() {
            _menuOpen = true;
            _menuContinueMode = shouldAutoPrompt;
          });
        }
        return;
      }

      if (openMenu) return;
    }

    await _openBooking();
  }
}

class _FooterSummary extends StatelessWidget {
  final LoungeDetailsState state;
  final LoungeModel lounge;
  final int selectedExtrasCount;
  final double selectedExtrasTotal;
  final AppColorTokens tokens;

  const _FooterSummary({
    required this.state,
    required this.lounge,
    required this.selectedExtrasCount,
    required this.selectedExtrasTotal,
    required this.tokens,
  });

  String _formatAmount(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);
  }

  double _startingPrice() {
    if (lounge.pricePerHour > 0) return lounge.pricePerHour;
    double? lowest;
    for (final room in state.rooms) {
      final rate = RoomRatePresentation.fromState(room, state).effective;
      if (rate > 0 && (lowest == null || rate < lowest)) {
        lowest = rate;
      }
    }
    return lowest ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    final selectedRooms = state.selectedRooms;
    final extrasNote = selectedExtrasCount > 0 && selectedExtrasTotal > 0
        ? AppStrings.inlineExtrasFooterSummary.tr(
            namedArgs: {
              'amount': _formatAmount(selectedExtrasTotal),
              'currency': AppStrings.egpSymbol.tr(),
              'count': '$selectedExtrasCount',
            },
          )
        : null;

    if (selectedRooms.isNotEmpty) {
      final roomsHourlyRate = selectedRooms.fold<double>(
        0,
        (sum, room) =>
            sum + RoomRatePresentation.fromState(room, state).effective,
      );
      final roomLabel = selectedRooms.length > 1
          ? AppStrings.selectedRoomsSummary.tr(
              namedArgs: {'count': '${selectedRooms.length}'},
            )
          : selectedRooms.first.getName(isArabic);

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (selectedRooms.length > 1)
            AppText(
              text: roomLabel,
              variant: AppTextVariant.overline,
              color: tokens.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (roomsHourlyRate > 0)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: PriceWidget(
                price: roomsHourlyRate,
                size: KazmoMoneySize.price,
                color: tokens.ink,
              ),
            )
          else
            AppText(
              text: AppStrings.priceOnRequest.tr(),
              variant: AppTextVariant.label,
              color: tokens.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (extrasNote != null)
            AppText(
              text: extrasNote,
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w700,
              color: tokens.accentText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      );
    }

    final startingPrice = _startingPrice();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (startingPrice > 0)
          AppText(
            text: AppStrings.startsAt.tr(),
            variant: AppTextVariant.overline,
            color: tokens.ink2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        if (startingPrice > 0)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: PriceWidget(
              price: startingPrice,
              size: KazmoMoneySize.price,
              color: tokens.ink,
            ),
          )
        else
          AppText(
            text: AppStrings.priceOnRequest.tr(),
            variant: AppTextVariant.label,
            color: tokens.ink2,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        if (extrasNote != null)
          AppText(
            text: extrasNote,
            variant: AppTextVariant.overline,
            fontWeight: FontWeight.w700,
            color: tokens.accentText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}
