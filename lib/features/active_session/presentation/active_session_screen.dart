import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/router/router_keys.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/widgets/badges/play_spot_status_pill.dart';
import '../../../../art_core/widgets/layout/app_dialog.dart';
import '../../../../art_core/widgets/navigation/kazmo_app_bar.dart';
import '../../../../art_core/widgets/notifications/game_hud_toast.dart';
import 'active_session_cubit.dart';
import 'active_session_state.dart';
import 'widgets/active_session_body.dart';
import 'widgets/extension_prompt_card.dart';

class ActiveSessionScreen extends StatefulWidget {
  final String? bookingId;
  final int? extensionMinutes;

  const ActiveSessionScreen({super.key, this.bookingId, this.extensionMinutes});

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen> {
  bool _showExtensionPrompt = false;
  int _promptMinutes = 30;

  @override
  void initState() {
    super.initState();
    final minutes = widget.extensionMinutes;
    if (minutes != null) {
      _promptMinutes = minutes;
      _showExtensionPrompt = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ActiveSessionCubit>().loadActiveSession(
          bookingId: widget.bookingId,
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant ActiveSessionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bookingId != oldWidget.bookingId ||
        widget.extensionMinutes != oldWidget.extensionMinutes) {
      _showExtensionPrompt = widget.extensionMinutes != null;
      _promptMinutes = widget.extensionMinutes ?? 30;
    }
    if (widget.bookingId != oldWidget.bookingId) {
      context.read<ActiveSessionCubit>().loadActiveSession(
        bookingId: widget.bookingId,
        force: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final router = GoRouter.maybeOf(context);
    final canPopRoute =
        Navigator.canPop(context) || (router?.canPop() ?? false);
    return PopScope(
      canPop: canPopRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        router?.goNamed(RouterKeys.home, extra: 0);
      },
      child: BlocListener<ActiveSessionCubit, ActiveSessionState>(
        listenWhen: (previous, current) =>
            previous.status != current.status ||
            previous.extendStatus != current.extendStatus ||
            previous.orderStatus != current.orderStatus ||
            previous.staffRequestStatus != current.staffRequestStatus ||
            previous.session?.extensionStatus !=
                current.session?.extensionStatus ||
            previous.session?.endTime != current.session?.endTime,
        listener: _handleStateChange,
        child: Scaffold(
          backgroundColor: tokens.canvas,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                BlocSelector<ActiveSessionCubit, ActiveSessionState, bool>(
                  selector: (state) =>
                      state.status == ActiveSessionStatus.loaded &&
                      state.session != null,
                  builder: (context, isLive) => KazmoAppBar(
                    title: AppStrings.activeSession.tr(),
                    end: isLive
                        ? PlaySpotStatusPill(
                            label: AppStrings.live.tr(),
                            tone: PlaySpotStatusTone.success,
                            showDot: true,
                          )
                        : null,
                  ),
                ),
                Expanded(child: ActiveSessionBody(bookingId: widget.bookingId)),
              ],
            ),
          ),
          bottomNavigationBar: _buildExtensionPrompt(context),
        ),
      ),
    );
  }

  Widget? _buildExtensionPrompt(BuildContext context) {
    if (!_showExtensionPrompt) return null;
    return BlocBuilder<ActiveSessionCubit, ActiveSessionState>(
      buildWhen: (previous, current) =>
          previous.session?.isOpenTime != current.session?.isOpenTime ||
          previous.session?.isExtensionPending !=
              current.session?.isExtensionPending,
      builder: (context, state) {
        final session = state.session;
        if (session == null ||
            session.isOpenTime ||
            session.isExtensionPending) {
          return const SizedBox.shrink();
        }
        return ExtensionPromptCard(
          initialMinutes: _promptMinutes,
          onDismiss: _dismissExtensionPrompt,
        );
      },
    );
  }

  void _dismissExtensionPrompt() {
    if (!mounted) return;
    setState(() => _showExtensionPrompt = false);
  }

  void _handleStateChange(BuildContext context, ActiveSessionState state) {
    final session = state.session;
    if (session != null && session.isExpiringSoon) {
      if (!session.isExtensionPending && !_showExtensionPrompt) {
        setState(() => _showExtensionPrompt = true);
      }
    }

    if (state.extendStatus == ActionStatus.success) {
      GameHudToast.show(
        context,
        AppStrings.extensionSentMsg.tr(),
        type: ToastType.info,
      );
    }
    if (state.orderStatus == ActionStatus.success) {
      GameHudToast.show(
        context,
        AppStrings.orderPlacedSuccess.tr(),
        type: ToastType.success,
      );
    }
    if (state.staffRequestStatus == ActionStatus.success) {
      _showStaffRequestSent(context);
    }
    if (session != null) {
      if (session.extensionStatus == 'approved') {
        GameHudToast.show(
          context,
          AppStrings.extensionApprovedMsg.tr(),
          type: ToastType.success,
        );
      } else if (session.extensionStatus == 'rejected') {
        GameHudToast.show(
          context,
          AppStrings.extensionDeclinedMsg.tr(),
          type: ToastType.warning,
        );
      }
    }

    final errorMessage = state.errorMessage;
    if (errorMessage != null &&
        (state.extendStatus == ActionStatus.error ||
            state.orderStatus == ActionStatus.error ||
            state.staffRequestStatus == ActionStatus.error)) {
      GameHudToast.show(context, errorMessage, type: ToastType.error);
    }

    if (state.extendStatus == ActionStatus.success ||
        state.extendStatus == ActionStatus.error ||
        state.orderStatus == ActionStatus.success ||
        state.orderStatus == ActionStatus.error ||
        state.staffRequestStatus == ActionStatus.success ||
        state.staffRequestStatus == ActionStatus.error) {
      context.read<ActiveSessionCubit>().clearActionStatuses();
    }
  }

  void _showStaffRequestSent(BuildContext context) {
    if (!context.mounted) return;
    AppDialog.show(
      context,
      type: AppDialogType.success,
      icon: Icons.notifications_active_rounded,
      title: AppStrings.requestSentTitle,
      description: AppStrings.staffRequestSentBody,
      confirmText: AppStrings.done,
    );
  }
}
