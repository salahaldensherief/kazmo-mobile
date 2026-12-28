import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/theme/app_typography_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/layout/app_bottom_sheet.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../active_session_cubit.dart';
import '../active_session_state.dart';
import 'extension_bottom_sheet.dart';
import 'menu_bottom_sheet.dart';

/// `Extend time` action plus the two `Order extras` / `Call staff` tiles.
class SessionActions extends StatelessWidget {
  const SessionActions({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveSessionCubit, ActiveSessionState>(
      buildWhen: (previous, current) =>
          previous.session != current.session ||
          previous.extendStatus != current.extendStatus ||
          previous.staffRequestStatus != current.staffRequestStatus,
      builder: (context, state) {
        final session = state.session;
        if (session == null) return const SizedBox.shrink();

        final isExtending = state.extendStatus == ActionStatus.loading;
        final isStaffLoading = state.staffRequestStatus == ActionStatus.loading;
        final extensionPending = session.isExtensionPending;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!session.isOpenTime) ...[
              AppButton(
                key: const ValueKey('extend-session-button'),
                block: true,
                variant: AppButtonVariant.primary,
                loading: isExtending,
                content: ButtonContent(
                  label: extensionPending
                      ? AppStrings.extensionPendingTitle.tr()
                      : AppStrings.extendTime.tr(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                ),
                behavior: ButtonBehavior.tap(
                  isEnabled: !extensionPending && !isExtending,
                  onTap: () => _openExtensionSheet(context),
                ),
              ),
              const SizedBox(height: AppSpacingTokens.s12),
            ],
            LayoutBuilder(
              builder: (context, constraints) {
                final staff = _SessionActionTile(
                  icon: Icons.notifications_active_rounded,
                  iconBackground: AppColorTokens.of(context).warningSoft,
                  iconColor: AppColorTokens.of(context).warning,
                  title: AppStrings.callStaff.tr(),
                  caption: AppStrings.helpOrQuestion.tr(),
                  loading: isStaffLoading,
                  onTap: isStaffLoading ? null : () => _requestStaff(context),
                );
                final extras = _SessionActionTile(
                  icon: Icons.local_cafe_rounded,
                  iconBackground: AppColorTokens.of(context).accentSoft,
                  iconColor: AppColorTokens.of(context).accent,
                  title: AppStrings.orderExtras.tr(),
                  caption: AppStrings.canteenAndDrinks.tr(),
                  onTap: () => _openExtrasSheet(context),
                );
                final scale = MediaQuery.textScalerOf(context);
                // Allow room for the icon, padding and a full action label.
                final minTileWidth =
                    scale.scale(AppTypographyTokens.bodyStrongSize) * 11;
                if (constraints.maxWidth <
                    minTileWidth * 2 + AppSpacingTokens.s12) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      extras,
                      const SizedBox(height: AppSpacingTokens.s12),
                      staff,
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: extras),
                      const SizedBox(width: AppSpacingTokens.s12),
                      Expanded(child: staff),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _openExtensionSheet(BuildContext context) async {
    final cubit = context.read<ActiveSessionCubit>();
    final session = cubit.state.session;
    if (session == null || session.isExtensionPending) return;
    await AppBottomSheet.show<void>(
      context: context,
      child: BlocProvider<ActiveSessionCubit>.value(
        value: cubit,
        child: ExtensionBottomSheet(bookingId: session.bookingId),
      ),
    );
  }

  Future<void> _openExtrasSheet(BuildContext context) async {
    final cubit = context.read<ActiveSessionCubit>();
    if (cubit.state.session == null) return;
    await AppBottomSheet.show<void>(
      context: context,
      child: BlocProvider<ActiveSessionCubit>.value(
        value: cubit,
        child: MenuBottomSheet(cubit: cubit),
      ),
    );
  }

  void _requestStaff(BuildContext context) {
    final cubit = context.read<ActiveSessionCubit>();
    if (cubit.state.session == null) return;
    if (cubit.state.staffRequestStatus == ActionStatus.loading) return;
    cubit.requestStaffAssistance('assistance', null);
  }
}

class _SessionActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String caption;
  final bool loading;
  final VoidCallback? onTap;

  const _SessionActionTile({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.caption,
    this.loading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PlaySpotSurfaceCard(
      tone: PlaySpotCardTone.tight,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(AppRadiusTokens.control),
            ),
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: iconColor,
                      ),
                    )
                  : Icon(icon, size: 17, color: iconColor),
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: title,
                  variant: AppTextVariant.bodyStrong,
                  color: tokens.ink,
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text: caption,
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
