import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/router/router_keys.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/time/app_clock.dart';
import '../../../../core/utils/localized_duration_formatter.dart';
import '../../../active_session/presentation/active_session_cubit.dart';
import '../../../active_session/presentation/active_session_state.dart';

/// High-attention Home banner for the customer's running play session.
///
/// Renders nothing unless a session is loaded. The whole banner is the tap
/// target and opens the canonical active-session screen.
class KazmoLiveBanner extends StatelessWidget {
  const KazmoLiveBanner({super.key});

  static const double _ringSize = 40;
  static const double _dotSize = 5;
  static const double _ctaHeight = 30;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveSessionCubit, ActiveSessionState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.session?.bookingId != current.session?.bookingId ||
          previous.session?.startTime != current.session?.startTime ||
          previous.session?.endTime != current.session?.endTime ||
          previous.session?.isOpenTime != current.session?.isOpenTime ||
          previous.session?.loungeName != current.session?.loungeName ||
          previous.session?.deviceName != current.session?.deviceName,
      builder: (context, state) {
        final session = state.session;
        if (state.status != ActiveSessionStatus.loaded || session == null) {
          return const SizedBox.shrink();
        }

        final tokens = AppColorTokens.of(context);
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacingTokens.s16,
            AppSpacingTokens.s12,
            AppSpacingTokens.s16,
            0,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => context.pushNamed(RouterKeys.activeSession),
              borderRadius: AppRadiusTokens.cardBorderRadius,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacingTokens.s12,
                  horizontal: AppSpacingTokens.s16,
                ),
                decoration: BoxDecoration(
                  color: tokens.live,
                  borderRadius: AppRadiusTokens.cardBorderRadius,
                ),
                child: AppClock(
                  child: Row(
                    children: [
                      Container(
                        width: _ringSize,
                        height: _ringSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.sports_esports_outlined,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: AppText(
                                    text: AppStrings.liveNow.tr(),
                                    variant: AppTextVariant.overline,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.accentBorder,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: AppSpacingTokens.s4),
                                Container(
                                  width: _dotSize,
                                  height: _dotSize,
                                  decoration: BoxDecoration(
                                    color: tokens.success,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacingTokens.s4),
                            AppText(
                              text:
                                  '${session.loungeName} \u00B7 ${session.deviceName}',
                              variant: AppTextVariant.label,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: AppSpacingTokens.s4),
                            _RemainingTime(
                              startTime: session.startTime,
                              endTime: session.endTime,
                              isOpenTime: session.isOpenTime,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s8),
                      Container(
                        height: _ctaHeight,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacingTokens.s12,
                        ),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: AppRadiusTokens.pillBorderRadius,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OpticalRowLabel(
                              child: AppText(
                                text: AppStrings.joinNow.tr(),
                                variant: AppTextVariant.overline,
                                fontWeight: FontWeight.w700,
                                color: tokens.live,
                                maxLines: 1,
                              ),
                            ),
                            const SizedBox(width: AppSpacingTokens.s4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 12,
                              color: tokens.live,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RemainingTime extends StatelessWidget {
  final DateTime startTime;
  final DateTime endTime;
  final bool isOpenTime;

  const _RemainingTime({
    required this.startTime,
    required this.endTime,
    required this.isOpenTime,
  });

  @override
  Widget build(BuildContext context) {
    final subtle = Colors.white.withValues(alpha: 0.85);
    return AppClockBuilder(
      builder: (context, now, child) {
        final isArabic = context.locale.languageCode == 'ar';
        if (isOpenTime) {
          final elapsed = now.difference(startTime);
          final minutes = elapsed.isNegative ? 0 : elapsed.inMinutes;
          return AppText(
            text:
                '${AppStrings.openTimeElapsed.tr()} \u00B7 '
                '${LocalizedDurationFormatter.formatPlayDuration(minutes, isArabic: isArabic)}',
            variant: AppTextVariant.caption,
            color: subtle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }
        final remaining = endTime.difference(now);
        if (remaining.inSeconds <= 0) {
          return AppText(
            text: AppStrings.overtime.tr(),
            variant: AppTextVariant.caption,
            color: subtle,
            maxLines: 1,
          );
        }
        return AppText(
          text: LocalizedDurationFormatter.formatRemainingTime(
            remaining,
            isArabic: isArabic,
          ),
          variant: AppTextVariant.caption,
          color: subtle,
          maxLines: 1,
        );
      },
    );
  }
}
