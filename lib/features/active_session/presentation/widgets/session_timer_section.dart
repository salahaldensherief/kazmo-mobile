import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../../../../art_core/widgets/time/app_clock.dart';
import '../../domain/entities/active_session.dart';
import '../active_session_cubit.dart';
import '../active_session_state.dart';
import 'kazmo_progress_ring.dart';

/// Server-clock countdown ring with the estimate supplied by the session entity.
///
/// Fixed-duration sessions clamp at `00:00:00` ("Time's Up") without counting
/// automatic overtime, and fire a deduplicated foreground alarm + banner once
/// per `(bookingId, endTime)`. Open-time sessions continue counting up.
class SessionTimerSection extends StatefulWidget {
  final VoidCallback? onTimeUpAlarm;

  const SessionTimerSection({super.key, this.onTimeUpAlarm});

  @override
  State<SessionTimerSection> createState() => _SessionTimerSectionState();
}

class _SessionTimerSectionState extends State<SessionTimerSection> {
  String? _alertedKey;

  void _triggerTimeUpAlarmOnce(ActiveSession session) {
    final key = '${session.bookingId}|${session.endTime.millisecondsSinceEpoch}';
    if (_alertedKey == key) return;
    _alertedKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final custom = widget.onTimeUpAlarm;
      if (custom != null) {
        custom();
      } else {
        unawaited(HapticFeedback.heavyImpact());
        unawaited(SystemSound.play(SystemSoundType.alert));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<ActiveSessionCubit, ActiveSessionState>(
      buildWhen: (previous, current) =>
          previous.session?.bookingId != current.session?.bookingId ||
          previous.session?.endTime != current.session?.endTime ||
          previous.session?.startTime != current.session?.startTime ||
          previous.session?.isOpenTime != current.session?.isOpenTime ||
          previous.session?.openTimeEndedAt !=
              current.session?.openTimeEndedAt ||
          previous.session?.serverClockOffset !=
              current.session?.serverClockOffset ||
          previous.session?.orders != current.session?.orders ||
          previous.session?.extensionsPrice !=
              current.session?.extensionsPrice ||
          previous.session?.basePrice != current.session?.basePrice,
      builder: (context, state) {
        final session = state.session;
        if (session == null) return const SizedBox.shrink();

        return RepaintBoundary(
          child: AppClockBuilder(
            builder: (context, deviceNow, child) {
              final now = session.serverNowAt(deviceNow);
              final isTimeUp =
                  !session.isOpenTime && !now.isBefore(session.endTime);
              if (isTimeUp) {
                _triggerTimeUpAlarmOnce(session);
              }
              final timeText = _formatClock(session, now, isTimeUp);
              final label = _resolveLabel(session, now, isTimeUp);
              final progress = _resolveProgress(session, now, isTimeUp);
              final cost = session.isOpenTime
                  ? const PriceWidget(variant: KazmoMoneyVariant.unknown)
                  : PriceWidget(
                      price: session.grandTotal,
                      size: KazmoMoneySize.compact,
                      color: tokens.accentText,
                    );
              final roomDisplay = session.roomName.isNotEmpty
                  ? session.roomName
                  : session.deviceName;

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: KazmoProgressRing(
                      progress: progress,
                      label: label,
                      timeText: timeText,
                      costLabel: AppStrings.estCost.tr(),
                      cost: cost,
                      arcColor: isTimeUp ? tokens.danger : tokens.accent,
                    ),
                  ),
                  if (isTimeUp) ...[
                    const SizedBox(height: AppSpacingTokens.s12),
                    KazmoAlert(
                      key: const ValueKey('mobile-session-time-up-alert'),
                      tone: KazmoAlertTone.danger,
                      icon: Icons.alarm_on_rounded,
                      title: AppStrings.sessionTimeUpAlarmTitle.tr(),
                      body: AppStrings.sessionTimeUpAlarmBody.tr(
                        namedArgs: {'room': roomDisplay},
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }

  String _resolveLabel(ActiveSession session, DateTime now, bool isTimeUp) {
    if (session.isOpenTime) {
      return AppStrings.openTimeElapsed.tr().toUpperCase();
    }
    if (isTimeUp) return AppStrings.sessionTimeUp.tr().toUpperCase();
    if (now.isBefore(session.startTime)) {
      return AppStrings.startsIn.tr().toUpperCase();
    }
    return AppStrings.remaining.tr().toUpperCase();
  }

  double _resolveProgress(ActiveSession session, DateTime now, bool isTimeUp) {
    if (session.isOpenTime || now.isBefore(session.startTime) || isTimeUp) {
      return isTimeUp ? 0 : 1;
    }
    final totalSeconds = session.endTime
        .difference(session.startTime)
        .inSeconds;
    if (totalSeconds <= 0) return 0;
    final remainingSeconds = session.endTime.difference(now).inSeconds;
    return (remainingSeconds / totalSeconds).clamp(0.0, 1.0);
  }

  String _formatClock(ActiveSession session, DateTime now, bool isTimeUp) {
    final Duration displayed;
    if (session.isOpenTime) {
      final endedAt = session.openTimeEndedAt ?? now;
      displayed = endedAt.isBefore(session.startTime)
          ? Duration.zero
          : endedAt.difference(session.startTime);
    } else if (isTimeUp) {
      displayed = Duration.zero;
    } else if (now.isBefore(session.startTime)) {
      displayed = session.startTime.difference(now);
    } else {
      displayed = session.endTime.difference(now);
    }
    final absolute = displayed.abs();
    final hours = absolute.inHours;
    final minutes = absolute.inMinutes.remainder(60);
    final seconds = absolute.inSeconds.remainder(60);
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}
