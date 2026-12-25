import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../art_core/app_strings.dart';
import '../../../../../art_core/router/router_keys.dart';
import '../../../../../art_core/theme/play_spot_theme.dart';
import '../../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../../art_core/widgets/buttons/res/button_style_config.dart';
import '../../../../../art_core/widgets/layout/app_loader.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import '../../../../../core/di.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';
import '../../data/models/booking_model.dart';
import '../quick_rebook_cubit.dart';
import '../quick_rebook_state.dart';
import 'quick_rebook_actions.dart';
import 'quick_rebook_addons_section.dart';
import 'quick_rebook_header.dart';
import 'quick_rebook_setup_summary.dart';
import 'quick_rebook_slots_section.dart';

class QuickRebookBottomSheet extends StatelessWidget {
  final BookingModel booking;

  const QuickRebookBottomSheet({super.key, required this.booking});

  static Future<void> show(BuildContext context, BookingModel booking) async {
    final cubit = sl<QuickRebookCubit>();
    unawaited(cubit.initQuickRebook(booking));

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: QuickRebookBottomSheet(booking: booking),
        ),
      );
    } finally {
      await cubit.close();
    }
  }

  Future<void> _proceedToQuickCheckout(BuildContext context) async {
    final router = GoRouter.of(context);
    final checkoutParams = await context
        .read<QuickRebookCubit>()
        .prepareCheckout();

    if (!context.mounted || checkoutParams == null) return;

    Navigator.of(context).pop();
    unawaited(router.pushNamed(RouterKeys.checkout, extra: checkoutParams));
  }

  void _navigateToCustomize(BuildContext context, QuickRebookState state) {
    final lounge = state.lounge;
    final room = state.room;
    if (lounge == null || room == null) return;

    final isArabic = context.locale.languageCode == 'ar';
    final addons = <Map<String, dynamic>>[];

    for (final entry in state.selectedAddonQuantities.entries) {
      final matches = state.availableExtras.where(
        (extra) => extra.id == entry.key,
      );
      if (matches.isEmpty) continue;

      final extra = matches.first;
      addons.add({
        'id': extra.id,
        'extra_id': extra.id,
        'name': isArabic ? extra.nameAr : extra.nameEn,
        'quantity': entry.value,
        'unit_price': extra.price,
      });
    }

    final params = BookingDetailsParams(
      lounge: lounge,
      rooms: [room],
      selectedDate: state.selectedDate,
      extras: addons,
      playMode: state.pastBooking?.playMode ?? 'single',
      extraControllers: state.pastBooking?.extraControllers ?? 0,
    );

    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.pushNamed(RouterKeys.booking, extra: params);
  }

  void _browseLounge(BuildContext context) {
    final loungeId = booking.loungeId;
    final router = GoRouter.of(context);

    Navigator.of(context).pop();
    if (loungeId != null && loungeId.isNotEmpty) {
      router.pushNamed(RouterKeys.loungeDetails, extra: {'loungeId': loungeId});
      return;
    }

    router.goNamed(RouterKeys.home);
  }

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: AppSpacingTokens.s20,
        end: AppSpacingTokens.s20,
        top: AppSpacingTokens.s16,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacingTokens.s24,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: colors.border),
      ),
      child: BlocBuilder<QuickRebookCubit, QuickRebookState>(
        buildWhen: (previous, current) => previous != current,
        builder: (context, state) {
          switch (state.status) {
            case QuickRebookStatus.initial:
            case QuickRebookStatus.loading:
              return _buildLoading(colors);
            case QuickRebookStatus.error:
            case QuickRebookStatus.unavailable:
              return _buildUnavailable(context, colors, state);
            case QuickRebookStatus.ready:
              return _buildReady(context, colors, state);
          }
        },
      ),
    );
  }

  Widget _buildLoading(PlaySpotColors colors) {
    return SizedBox(
      height: AppComponentTokens.quickRebookListHeight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const AppLoader(size: 40),
          const SizedBox(height: AppSpacingTokens.s16),
          AppText(
            text: AppStrings.quickRebookChecking.tr(),
            variant: AppTextVariant.label,
            color: colors.inkSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildUnavailable(
    BuildContext context,
    PlaySpotColors colors,
    QuickRebookState state,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacingTokens.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_busy_rounded, color: colors.warning, size: 48),
          const SizedBox(height: AppSpacingTokens.s12),
          AppText(
            text: state.status == QuickRebookStatus.error
                ? AppStrings.somethingWentWrong.tr()
                : AppStrings.quickRebookUnavailableTitle.tr(),
            variant: AppTextVariant.subheading,
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: state.status == QuickRebookStatus.error
                ? AppStrings.quickRebookSlotsLoadFailed.tr()
                : AppStrings.quickRebookUnavailableMessage.tr(),
            variant: AppTextVariant.caption,
            color: colors.inkSecondary,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacingTokens.s20),
          if (state.status == QuickRebookStatus.error) ...[
            AppButton(
              content: ButtonContent(label: AppStrings.retry.tr()),
              buttonConfig: ButtonConfig.gradient(
                gradient: colors.primaryGradient,
                glowColor: colors.accent,
                height: 48,
                borderRadius: 999,
              ),
              behavior: ButtonBehavior.tap(
                onTap: () => context.read<QuickRebookCubit>().changeDate(
                  state.selectedDate,
                ),
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s12),
          ],
          AppButton(
            content: ButtonContent(
              label: AppStrings.quickRebookBrowseLounge.tr(),
            ),
            buttonConfig: ButtonConfig.gradient(
              gradient: colors.primaryGradient,
              glowColor: colors.accent,
              height: 48,
              borderRadius: 999,
            ),
            behavior: ButtonBehavior.tap(onTap: () => _browseLounge(context)),
          ),
        ],
      ),
    );
  }

  Widget _buildReady(
    BuildContext context,
    PlaySpotColors colors,
    QuickRebookState state,
  ) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: EdgeInsets.only(bottom: AppSpacingTokens.s16),
              decoration: BoxDecoration(
                color: colors.borderStrong,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          QuickRebookHeader(onClose: () => Navigator.of(context).pop()),
          const SizedBox(height: AppSpacingTokens.s16),
          QuickRebookSetupSummary(booking: booking, state: state),
          const SizedBox(height: AppSpacingTokens.s16),
          QuickRebookSlotsSection(state: state),
          if (state.availableExtras.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s16),
            QuickRebookAddonsSection(state: state),
          ],
          const SizedBox(height: AppSpacingTokens.s16),
          QuickRebookActions(
            canCheckout: state.selectedSlot != null,
            onCheckout: () => _proceedToQuickCheckout(context),
            onCustomize: () => _navigateToCustomize(context, state),
          ),
        ],
      ),
    );
  }
}
