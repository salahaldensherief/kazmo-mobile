import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';

class LoungeFutureBookingBanner extends StatelessWidget {
  final DateTime availableFrom;
  const LoungeFutureBookingBanner({super.key, required this.availableFrom});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(
      AppSpacingTokens.s16,
      0,
      AppSpacingTokens.s16,
      AppSpacingTokens.s16,
    ),
    child: AppText(
      text: AppStrings.futureBookingsAvailableFrom.tr(
        args: [
          DateFormat.yMd(context.locale.languageCode).format(availableFrom),
        ],
      ),
    ),
  );
}
