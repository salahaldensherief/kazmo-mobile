import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../../../../art_core/widgets/time/app_clock.dart';
import '../../domain/entities/active_session.dart';
import '../active_session_cubit.dart';
import '../active_session_state.dart';
import 'kazmo_progress_ring.dart';

/// Server-clock countdown ring with the estimate supplied by the session entity.
class SessionTimerSection extends StatelessWidget {
  const SessionTimerSection({super.key});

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
              final overtime =
                  !session.isOpenTime && now.isAfter(session.endTime);
              final timeText = _formatClock(session, now);
              final label = _resolveLabel(session, now, overtime);
              final progress = _resolveProgress(session, now, overtime);
              final cost = session.isOpenTime
                  ? const PriceWidget(variant: KazmoMoneyVariant.unknown)
                  : PriceWidget(
                      price: session.grandTotal,
                      size: KazmoMoneySize.compact,
                      color: tokens.accentText,
                    );

              return Center(
                child: KazmoProgressRing(
                  progress: progress,
                  label: label,
                  timeText: timeText,
                  costLabel: AppStrings.estCost.tr(),
                  cost: cost,
                  arcColor: overtime ? tokens.danger : tokens.accent,
                ),
              );
            },
          ),
        );
      },
    );
  }

  String _resolveLabel(ActiveSession session, DateTime now, bool overtime) {
    if (session.isOpenTime) {
      return AppStrings.openTimeElapsed.tr().toUpperCase();
    }
    if (overtime) return AppStrings.overtime.tr().toUpperCase();
    if (now.isBefore(session.startTime)) {
      return AppStrings.startsIn.tr().toUpperCase();
    }
    return AppStrings.remaining.tr().toUpperCase();
  }

  double _resolveProgress(ActiveSession session, DateTime now, bool overtime) {
    if (session.isOpenTime || now.isBefore(session.startTime) || overtime) {
      return overtime ? 0 : 1;
    }
    final totalSeconds = session.endTime
        .difference(session.startTime)
        .inSeconds;
    if (totalSeconds <= 0) return 0;
    final remainingSeconds = session.endTime.difference(now).inSeconds;
    return remainingSeconds / totalSeconds;
  }

  String _formatClock(ActiveSession session, DateTime now) {
    final Duration displayed;
    if (session.isOpenTime) {
      final endedAt = session.openTimeEndedAt ?? now;
      displayed = endedAt.difference(session.startTime);
    } else if (now.isAfter(session.endTime)) {
      displayed = now.difference(session.endTime);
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
