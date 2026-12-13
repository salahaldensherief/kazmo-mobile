import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/widgets/buttons/directions_button.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';

/// About / plan-visit / payment rows shown under the lounge details hero.
class LoungeFactsCard extends StatelessWidget {
  final LoungeModel lounge;

  const LoungeFactsCard({super.key, required this.lounge});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    final description = (lounge.getDescription(isArabic) ?? '').trim();
    final address = (lounge.address ?? '').trim();
    final methods = [
      if (lounge.allowCashPayment) AppStrings.loungePaymentCash.tr(),
      if (lounge.effectiveWalletNumber?.trim().isNotEmpty ?? false)
        AppStrings.loungePaymentWallet.tr(),
      if (lounge.effectiveInstapayHandle?.trim().isNotEmpty ?? false)
        AppStrings.loungePaymentInstapay.tr(),
    ];

    final rows = <Widget>[
      if (description.isNotEmpty)
        KazmoListRow(
          icon: Icons.info_outline_rounded,
          tone: KazmoListRowTone.accent,
          label: AppStrings.loungeAboutSection.tr(),
          subtitle: description,
          chevron: false,
          isLast: false,
        ),
      KazmoListRow(
        icon: Icons.near_me_outlined,
        tone: KazmoListRowTone.accent,
        label: AppStrings.loungeVisitSection.tr(),
        subtitle: address.isEmpty ? null : address,
        trailing: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 132),
          child: DirectionsButton(lat: lounge.lat, lng: lounge.lng, height: 48),
        ),
        chevron: false,
        isLast: methods.isEmpty,
      ),
      if (methods.isNotEmpty)
        KazmoListRow(
          icon: Icons.account_balance_wallet_outlined,
          tone: KazmoListRowTone.accent,
          label: AppStrings.loungePaymentSection.tr(),
          subtitle: methods.join(' · '),
          chevron: false,
          isLast: true,
        ),
    ];

    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}
