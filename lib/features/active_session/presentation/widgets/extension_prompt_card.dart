import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/chips/play_spot_filter_pill.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../active_session_cubit.dart';
import '../active_session_state.dart';

/// Expiring-soon nudge shown above the screen body. The selection only chooses
/// how many minutes to request; the cubit still owns the extension RPC.
class ExtensionPromptCard extends StatefulWidget {
  final int initialMinutes;
  final VoidCallback onDismiss;

  const ExtensionPromptCard({
    super.key,
    this.initialMinutes = 30,
    required this.onDismiss,
  });

  @override
  State<ExtensionPromptCard> createState() => _ExtensionPromptCardState();
}

class _ExtensionPromptCardState extends State<ExtensionPromptCard> {
  late int _selectedMinutes;

  @override
  void initState() {
    super.initState();
    _selectedMinutes = widget.initialMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActiveSessionCubit>();
    final tokens = AppColorTokens.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacingTokens.s16,
          AppSpacingTokens.s8,
          AppSpacingTokens.s16,
          AppSpacingTokens.s12,
        ),
        child: PlaySpotSurfaceCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: tokens.accentSoft,
                      borderRadius: BorderRadius.circular(
                        AppRadiusTokens.control,
                      ),
                    ),
                    child: Icon(
                      Icons.timer_rounded,
                      size: 18,
                      color: tokens.accent,
                    ),
                  ),
                  const SizedBox(width: AppSpacingTokens.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppText(
                          text: AppStrings.extendTime.tr(),
                          variant: AppTextVariant.bodyStrong,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        AppText(
                          text: AppStrings.sessionExpiringPromptSubtitle.tr(),
                          variant: AppTextVariant.caption,
                          color: tokens.ink2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onDismiss,
                    tooltip: AppStrings.close.tr(),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(Icons.close_rounded, color: tokens.ink2),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacingTokens.s8,
                runSpacing: AppSpacingTokens.s8,
                children: [
                  for (final minutes in const [15, 30, 60])
                    PlaySpotFilterPill(
                      label: _labelFor(minutes),
                      selected: _selectedMinutes == minutes,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedMinutes = minutes);
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              BlocBuilder<ActiveSessionCubit, ActiveSessionState>(
                buildWhen: (previous, current) =>
                    previous.extendStatus != current.extendStatus ||
                    previous.extensionQuotes != current.extensionQuotes ||
                    previous.extensionAvailability !=
                        current.extensionAvailability,
                builder: (context, state) {
                  final loading = state.extendStatus == ActionStatus.loading;
                  final availability =
                      state.extensionAvailability[_selectedMinutes];
                  final hasConflict =
                      availability != null && !availability.available;
                  final conflictTime = availability?.nextStartTime ?? '--:--';
                  final maxMins = availability?.maxAvailableMinutes;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasConflict) ...[
                        KazmoAlert(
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
                      Row(
                        children: [
                          Expanded(
                            child: AppText(
                              text: AppStrings.expectedCost.tr(),
                              variant: AppTextVariant.caption,
                              color: tokens.ink2,
                            ),
                          ),
                          const SizedBox(width: AppSpacingTokens.s8),
                          PriceWidget(
                            price: cubit.calculateExtensionCost(
                              _selectedMinutes,
                            ),
                            size: KazmoMoneySize.price,
                            color: tokens.accentText,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacingTokens.s8),
                      AppButton(
                        block: true,
                        variant: AppButtonVariant.success,
                        size: AppButtonSize.compact,
                        loading: loading,
                        content: ButtonContent(
                          label: AppStrings.confirmExtensionTitle.tr(),
                        ),
                        behavior: ButtonBehavior.tap(
                          isEnabled: !loading && !hasConflict,
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            cubit.requestExtension(_selectedMinutes);
                            widget.onDismiss();
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _labelFor(int minutes) {
    return switch (minutes) {
      15 => AppStrings.min15.tr(),
      30 => AppStrings.min30.tr(),
      60 => AppStrings.hr1.tr(),
      _ => AppStrings.min30.tr(),
    };
  }
}
