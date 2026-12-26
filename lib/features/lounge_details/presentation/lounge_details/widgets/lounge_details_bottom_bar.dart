import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/layout/sticky_bottom_bar.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';

import '../lounge_booking_selection.dart';
import '../lounge_details_cubit.dart';
import '../lounge_details_state.dart';
import 'booking_canteen_panel.dart';

/// Sticky booking footer: `Starts at` price summary plus the continue action.
class LoungeDetailsBottomBar extends StatefulWidget {
  final LoungeModel lounge;
  const LoungeDetailsBottomBar({super.key, required this.lounge});

  @override
  State<LoungeDetailsBottomBar> createState() => _LoungeDetailsBottomBarState();
}

class _LoungeDetailsBottomBarState extends State<LoungeDetailsBottomBar> {
  bool _checkingMenu = false;
  bool _menuOpen = false;
  void _closeMenu(bool keepExtras) {
    if (!keepExtras) context.read<LoungeDetailsCubit>().clearSelectedExtras();
    setState(() => _menuOpen = false);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
        buildWhen: (a, b) =>
            a.selectedRoomIds != b.selectedRoomIds ||
            a.rooms != b.rooms ||
            a.extras != b.extras ||
            a.selectedExtras != b.selectedExtras ||
            a.lounge != b.lounge ||
            a.operatingStatus != b.operatingStatus ||
            a.isDateLoading != b.isDateLoading ||
            a.status != b.status ||
            a.availabilityLoadFailed != b.availabilityLoadFailed ||
            a.bookedRoomIds != b.bookedRoomIds,
        builder: (context, state) {
          if (_menuOpen) {
            return Positioned.fill(
              child: PopScope<Object?>(
                canPop: false,
                onPopInvokedWithResult: (didPop, result) {
                  if (!didPop && mounted) _closeMenu(true);
                },
                child: BlockSemantics(
                  child: BookingCanteenPanel(onClose: _closeMenu),
                ),
              ),
            );
          }
          final tokens = AppColorTokens.of(context);
          final lounge = state.lounge ?? widget.lounge;
          final selection = LoungeBookingSelection(state, lounge);
          final isActive = selection.isEnabled && !_checkingMenu;
          final hasExtras =
              isActive && state.extras.any((extra) => extra.isAvailable);
          final selectedExtrasCount = state.selectedExtras.values.fold<int>(
            0,
            (sum, qty) => sum + qty,
          );
          final selectedRooms = state.rooms
              .where((r) => state.selectedRoomIds.contains(r.id))
              .toList();
          final displayPrice = selectedRooms.isNotEmpty
              ? selectedRooms.fold<double>(
                  0,
                  (sum, r) => sum + r.effectivePrice,
                )
              : lounge.pricePerHour;
          final summaryCaption = selectedRooms.isNotEmpty
              ? '${selectedRooms.length} ${AppStrings.selectedRooms.tr()}'
              : AppStrings.startsAt.tr();
          return KazmoFooterBar(
            summary: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (displayPrice > 0)
                  AppText(
                    text: summaryCaption,
                    variant: AppTextVariant.overline,
                    color: tokens.ink2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (displayPrice > 0)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: PriceWidget(
                      price: displayPrice,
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
              ],
            ),
            primaryAction: Row(
              children: [
                if (hasExtras) ...[
                  Semantics(
                    button: true,
                    label: AppStrings.extras.tr(),
                    child: Tooltip(
                      message: AppStrings.extras.tr(),
                      child: Material(
                        color: selectedExtrasCount > 0
                            ? tokens.accentSoft
                            : tokens.surfaceSubtle,
                        borderRadius: AppRadiusTokens.controlBorderRadius,
                        child: InkWell(
                          borderRadius: AppRadiusTokens.controlBorderRadius,
                          onTap: () => _book(context, openMenu: true),
                          child: Container(
                            width: AppComponentTokens.buttonHeight,
                            height: AppComponentTokens.buttonHeight,
                            decoration: BoxDecoration(
                              borderRadius: AppRadiusTokens.controlBorderRadius,
                              border: Border.all(
                                color: selectedExtrasCount > 0
                                    ? tokens.accent
                                    : tokens.borderControl,
                              ),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  Icons.local_cafe_outlined,
                                  size: 20,
                                  color: selectedExtrasCount > 0
                                      ? tokens.accent
                                      : tokens.ink,
                                ),
                                if (selectedExtrasCount > 0)
                                  PositionedDirectional(
                                    top: 4,
                                    end: 4,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacingTokens.s4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tokens.accent,
                                        borderRadius:
                                            AppRadiusTokens.pillBorderRadius,
                                      ),
                                      child: AppText(
                                        text: '$selectedExtrasCount',
                                        variant: AppTextVariant.overline,
                                        color: tokens.onAccent,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacingTokens.s8),
                ],
                Expanded(
                  child: AppButton(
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
                ),
              ],
            ),
          );
        },
      );

  String _label(LoungeDetailsState state, bool isActive) {
    if (_checkingMenu) return AppStrings.bookingCanteenCheckingMenu.tr();
    if (isActive) return AppStrings.continueToBooking.tr();
    if (state.status == LoungeDetailsStatus.loading || state.isDateLoading) {
      return AppStrings.selectRoomsPrompt.tr();
    }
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

  Future<void> _book(BuildContext context, {bool openMenu = false}) async {
    if (_checkingMenu) return;
    final cubit = context.read<LoungeDetailsCubit>();
    final state = cubit.state;
    final lounge = state.lounge ?? widget.lounge;
    if (LoungeBookingSelection(state, lounge).params == null) {
      return;
    }
    if (openMenu || state.selectedExtras.isNotEmpty) {
      setState(() => _checkingMenu = true);
      final bool? hasCanteen;
      try {
        hasCanteen = await cubit.refreshBookingCanteen(lounge.id);
      } finally {
        if (mounted) setState(() => _checkingMenu = false);
      }
      if (!context.mounted) return;
      if (hasCanteen == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: AppText(text: AppStrings.canteenRefreshError.tr())),
        );
        return;
      }
      if (openMenu && hasCanteen) {
        if (LoungeBookingSelection(
              cubit.state,
              cubit.state.lounge ?? widget.lounge,
            ).params !=
            null) {
          setState(() => _menuOpen = true);
        }
        return;
      }

      if (openMenu) return;
    }

    final currentState = cubit.state;
    final params = LoungeBookingSelection(
      currentState,
      currentState.lounge ?? widget.lounge,
    ).params;
    if (params != null && context.mounted) {
      unawaited(context.pushNamed(RouterKeys.booking, extra: params));
    }
  }
}
