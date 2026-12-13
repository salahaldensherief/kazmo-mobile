import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/utils/app_logger.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/features/profile/presentation/widgets/kazmo_share_card.dart';

import '../profile_cubit.dart';
import '../profile_state.dart';

class ReferralCard extends StatelessWidget {
  const ReferralCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      buildWhen: (previous, current) =>
          previous.user != current.user ||
          previous.referralStats != current.referralStats,
      builder: (context, state) {
        final stats = state.referralStats;
        final statsCode = stats?.referralCode ?? '';
        final referralCode = statsCode.isNotEmpty
            ? statsCode
            : (state.user?.referralCode ?? 'KAZMO');
        final invitedCount = stats?.invitedUsersCount ?? 0;

        return KazmoShareCard(
          referralCode: referralCode,
          invitedCount: invitedCount,
          onCopyCode: () {
            Clipboard.setData(ClipboardData(text: referralCode));
            GameHudToast.show(
              context,
              AppStrings.codeCopied.tr(),
              type: ToastType.success,
            );
          },
          onShare: () async {
            final shareText = AppStrings.shareMessage.tr(args: [referralCode]);
            try {
              await SharePlus.instance.share(ShareParams(text: shareText));
            } on Object catch (e) {
              AppLogger.error('Referral share failed', e);
            }
          },
        );
      },
    );
  }
}
