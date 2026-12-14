import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';

/// Error surface for the lounge details screen: KAZMO app bar plus a retryable
/// error state.
class LoungeDetailsErrorView extends StatelessWidget {
  final VoidCallback? onRetry;

  const LoungeDetailsErrorView({super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          KazmoAppBar(
            title: AppStrings.loungeVenue.tr(),
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: KazmoErrorState(
              title: AppStrings.somethingWentWrong,
              onRetry: onRetry,
            ),
          ),
        ],
      ),
    );
  }
}
