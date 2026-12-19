import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_dialog.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QrLocationDialog extends StatelessWidget {
  final String mapsLink;
  final String loungeName;

  const QrLocationDialog({
    super.key,
    required this.mapsLink,
    required this.loungeName,
  });

  static bool isValidLocationUrl(String rawUrl) {
    final clean = rawUrl.trim();
    if (clean.isEmpty) return false;

    final uri = Uri.tryParse(clean);
    if (uri == null) return false;

    if (!uri.hasScheme || !uri.hasAuthority) return false;

    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return false;

    if (uri.host.trim().isEmpty) return false;

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return AppDialog(
      type: AppDialogType.info,
      icon: Icons.location_on_outlined,
      localized: true,
      title: AppStrings.loungeLocation.tr(),
      description: loungeName,
      confirmText: AppStrings.close,
      extra: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          isValidLocationUrl(mapsLink)
              ? Container(
                  padding: EdgeInsets.all(AppSpacingTokens.s16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
                    border: Border.all(color: colors.border),
                  ),
                  child: QrImageView(
                    data: mapsLink.trim(),
                    version: QrVersions.auto,
                    size: AppComponentTokens.extent200,
                    gapless: false,
                  ),
                )
              : Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacingTokens.s32),
                  child: AppText(
                    text: AppStrings.directionsCoordinatesUnavailable.tr(),
                    variant: AppTextVariant.body,
                    color: colors.ink2,
                    textAlign: TextAlign.center,
                  ),
                ),
          const SizedBox(height: AppSpacingTokens.s12),
          AppText(
            text: AppStrings.scanDirections.tr(),
            variant: AppTextVariant.caption,
            color: colors.ink2,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
