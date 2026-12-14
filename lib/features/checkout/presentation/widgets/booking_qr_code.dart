import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';

/// White 148 x 148 KAZMO QR plate. It is rendered only after the lounge
/// confirms the booking.
class KazmoQRCode extends StatelessWidget {
  final String data;

  const KazmoQRCode({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      width: 148,
      height: 148,
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadiusTokens.cardBorderRadius,
        border: Border.all(color: tokens.border),
      ),
      child: QrImageView(
        data: data,
        version: QrVersions.auto,
        gapless: false,
        backgroundColor: Colors.white,
      ),
    );
  }
}
