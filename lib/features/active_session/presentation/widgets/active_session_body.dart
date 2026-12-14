import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/layout/app_refresh_indicator.dart';
import '../../../../art_core/widgets/layout/app_state_view.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../domain/entities/active_session.dart';
import '../active_session_cubit.dart';
import '../active_session_state.dart';
import 'billing_breakdown.dart';
import 'lounge_review_bottom_sheet.dart';
import 'session_actions.dart';
import 'session_station_card.dart';
import 'session_summary_card.dart';
import 'session_timer_section.dart';
import 'upsell_suggestion_banner.dart';

/// State composer for `active-session` (`loading`, `error`, `empty`, loaded).
class ActiveSessionBody extends StatelessWidget {
  const ActiveSessionBody({super.key});

  void _showReviewBottomSheet(BuildContext context, ActiveSession session) {
    final cubit = context.read<ActiveSessionCubit>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: false,
      isDismissible: false,
      builder: (context) => LoungeReviewBottomSheet(
        loungeName: session.loungeName,
        onSubmit: (rating, comment) => cubit.submitReview(
          rating: rating,
          comment: comment,
          reviewSession: session,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveSessionCubit, ActiveSessionState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.session != current.session ||
          previous.completedSession != current.completedSession ||
          previous.errorMessage != current.errorMessage,
      builder: (context, state) {
        if (state.status == ActiveSessionStatus.loading ||
            state.status == ActiveSessionStatus.initial) {
          return const _SessionLoadingBlock();
        }

        if (state.status == ActiveSessionStatus.error) {
          return KazmoErrorState(
            title: AppStrings.activeSessionErrorTitle,
            subtitle: state.errorMessage ?? AppStrings.activeSessionErrorBody,
            onRetry: () =>
                context.read<ActiveSessionCubit>().loadActiveSession(),
          );
        }

        final completed = state.completedSession;
        if (state.status == ActiveSessionStatus.empty && completed != null) {
          return SessionSummaryCard(
            session: completed,
            onRateExperience: () => _showReviewBottomSheet(context, completed),
          );
        }

        final session = state.session;
        if (state.status == ActiveSessionStatus.empty || session == null) {
          return AppRefreshIndicator(
            onRefresh: () =>
                context.read<ActiveSessionCubit>().loadActiveSession(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.sizeOf(context).height * 0.7,
                ),
                child: KazmoEmptyState(
                  title: AppStrings.noUpcomingBookings,
                  subtitle: AppStrings.noActiveSessionMsg,
                  icon: Icons.sports_esports_rounded,
                ),
              ),
            ),
          );
        }

        return AppRefreshIndicator(
          onRefresh: () =>
              context.read<ActiveSessionCubit>().loadActiveSession(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacingTokens.s16,
              AppSpacingTokens.s4,
              AppSpacingTokens.s16,
              AppSpacingTokens.s32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SessionTimerSection(),
                const SizedBox(height: AppSpacingTokens.s16),
                if (session.isExtensionPending) ...[
                  _PendingExtensionAlert(session: session),
                  const SizedBox(height: AppSpacingTokens.s12),
                ],
                SessionStationCard(session: session),
                const SizedBox(height: AppSpacingTokens.s12),
                const SessionActions(),
                const SizedBox(height: AppSpacingTokens.s12),
                const UpsellSuggestionBanner(),
                BillingBreakdownWidget(session: session),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SessionLoadingBlock extends StatelessWidget {
  const _SessionLoadingBlock();

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacingTokens.s32,
          vertical: AppSpacingTokens.s32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 54,
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadiusTokens.card),
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            Container(
              width: 130,
              height: 12,
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadiusTokens.badge),
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            AppText(
              text: AppStrings.connectingSession.tr(),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingExtensionAlert extends StatelessWidget {
  final ActiveSession session;

  const _PendingExtensionAlert({required this.session});

  @override
  Widget build(BuildContext context) {
    final minutes = session.requestedExtensionMinutes ?? 30;
    return KazmoAlert(
      tone: KazmoAlertTone.warning,
      icon: Icons.hourglass_top_rounded,
      title: AppStrings.extensionPendingTitle.tr(),
      body: AppStrings.extensionPendingSubtitle.tr(args: [minutes.toString()]),
    );
  }
}
