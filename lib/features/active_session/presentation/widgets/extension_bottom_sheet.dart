import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/controls/kazmo_toggle.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../../domain/entities/active_session.dart';
import '../active_session_cubit.dart';
import '../active_session_state.dart';

/// Extend-time sheet. Every duration shows the figure the cubit resolves for
/// that duration (server quote when loaded, entity estimate before it arrives).
class ExtensionBottomSheet extends StatefulWidget {
  final String bookingId;

  const ExtensionBottomSheet({super.key, required this.bookingId});

  @override
  State<ExtensionBottomSheet> createState() => _ExtensionBottomSheetState();
}

class _ExtensionBottomSheetState extends State<ExtensionBottomSheet> {
  static const List<int> _durations = [30, 60, 90];

  int _minutes = 30;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<ActiveSessionCubit>();
      for (final mins in _durations) {
        cubit.loadExtensionAvailability(mins);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<ActiveSessionCubit, ActiveSessionState>(
      buildWhen: (previous, current) =>
          previous.session != current.session ||
          previous.extensionQuotes != current.extensionQuotes ||
          previous.extensionAvailability != current.extensionAvailability ||
          previous.extendStatus != current.extendStatus,
      builder: (context, state) {
        final session = state.session;
        final cubit = context.read<ActiveSessionCubit>();
        final valid =
            session?.bookingId == widget.bookingId &&
            session?.isExtensionPending != true;
        final submitting =
            _submitted || state.extendStatus == ActionStatus.loading;
        final selectedAvailability = state.extensionAvailability[_minutes];
        final hasConflict =
            selectedAvailability != null && !selectedAvailability.available;
        final conflictTime = selectedAvailability?.nextStartTime ?? '--:--';
        final maxMins = selectedAvailability?.maxAvailableMinutes;

        return Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacingTokens.s16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SheetTitle(onClose: () => Navigator.of(context).pop()),
                const SizedBox(height: AppSpacingTokens.s8),
                AppText(
                  text:
                      (_durations.every(state.extensionQuotes.containsKey)
                              ? AppStrings.extendSessionHint
                              : AppStrings.extensionEstimateHint)
                          .tr(),
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                for (final minutes in _durations) ...[
                  _DurationOption(
                    key: ValueKey('extension-option-$minutes'),
                    minutes: minutes,
                    selected: _minutes == minutes,
                    price: cubit.calculateExtensionCost(minutes),
                    originalPrice: _originalPrice(session, minutes, cubit),
                    enabled: valid && !submitting,
                    onSelected: () {
                      setState(() => _minutes = minutes);
                      cubit.loadExtensionAvailability(minutes);
                    },
                  ),
                  const SizedBox(height: AppSpacingTokens.s8),
                ],
                if (hasConflict) ...[
                  KazmoAlert(
                    key: const ValueKey('mobile-extension-conflict-alert'),
                    tone: KazmoAlertTone.danger,
                    icon: Icons.event_busy_rounded,
                    title: AppStrings.extensionConflictNotice.tr(
                      namedArgs: {'time': conflictTime},
                    ),
                    body: (maxMins != null && maxMins > 0)
                        ? AppStrings.extensionConflictMaxMinutes.tr(
                            namedArgs: {'minutes': '$maxMins'},
                          )
                        : AppStrings.extensionConflictNoMinutes.tr(),
                  ),
                  const SizedBox(height: AppSpacingTokens.s8),
                ],
                const SizedBox(height: AppSpacingTokens.s8),
                AppButton(
                  key: const ValueKey('extension-confirm'),
                  block: true,
                  variant: AppButtonVariant.success,
                  loading: submitting,
                  content: ButtonContent(
                    label: AppStrings.confirmExtension.tr(),
                  ),
                  behavior: ButtonBehavior.tap(
                    isEnabled: valid && !submitting && !hasConflict,
                    onTap: _confirm,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  double? _originalPrice(
    ActiveSession? session,
    int minutes,
    ActiveSessionCubit cubit,
  ) {
    if (session == null) return null;
    final estimate = session.calculateExtensionCost(minutes);
    final quoted = cubit.calculateExtensionCost(minutes);
    return quoted < estimate && estimate > 0 ? estimate : null;
  }

  Future<void> _confirm() async {
    final cubit = context.read<ActiveSessionCubit>();
    if (_submitted) return;
    if (cubit.state.session?.bookingId != widget.bookingId) return;
    if (cubit.state.session?.isExtensionPending == true) return;
    setState(() => _submitted = true);
    await cubit.requestExtension(_minutes);
    if (!mounted) return;
    if (cubit.state.extendStatus == ActionStatus.success) {
      Navigator.of(context).pop();
    } else {
      setState(() => _submitted = false);
    }
  }
}

class _SheetTitle extends StatelessWidget {
  final VoidCallback onClose;

  const _SheetTitle({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Row(
      children: [
        Expanded(
          child: AppText(
            text: AppStrings.extendSessionTitle.tr(),
            variant: AppTextVariant.heading,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        IconButton(
          onPressed: onClose,
          tooltip: AppStrings.close.tr(),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(Icons.close_rounded, color: tokens.ink2),
        ),
      ],
    );
  }
}

class _DurationOption extends StatelessWidget {
  final int minutes;
  final bool selected;
  final double price;
  final double? originalPrice;
  final bool enabled;
  final VoidCallback onSelected;

  const _DurationOption({
    super.key,
    required this.minutes,
    required this.selected,
    required this.price,
    required this.originalPrice,
    required this.enabled,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final original = originalPrice;
    return PlaySpotSurfaceCard(
      tone: PlaySpotCardTone.tight,
      selected: selected,
      backgroundColor: selected ? tokens.accentSoft : null,
      onTap: enabled ? onSelected : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: _durationLabel(),
                  variant: AppTextVariant.bodyStrong,
                  color: enabled ? tokens.ink : tokens.inkMuted,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                PriceWidget(
                  price: price,
                  originalAmount: original,
                  variant: original == null
                      ? KazmoMoneyVariant.amount
                      : KazmoMoneyVariant.discountPair,
                  size: KazmoMoneySize.compact,
                  color: enabled ? tokens.accent : tokens.inkMuted,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          KazmoToggle(
            kind: KazmoToggleKind.radio,
            value: selected,
            onChanged: enabled ? (_) => onSelected() : null,
          ),
        ],
      ),
    );
  }

  String _durationLabel() {
    return switch (minutes) {
      15 => AppStrings.min15.tr(),
      30 => AppStrings.min30.tr(),
      60 => AppStrings.hr1.tr(),
      90 => AppStrings.min90.tr(),
      _ => '$minutes ${AppStrings.minutesShort.tr()}',
    };
  }
}
