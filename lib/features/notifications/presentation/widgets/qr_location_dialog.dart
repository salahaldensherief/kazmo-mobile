import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/play_spot_theme.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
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
    final colors = PlaySpotColors.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: AppSpacingTokens.s24),
      child: PlaySpotSurfaceCard(
        borderRadius: 24,
        padding: EdgeInsets.all(AppSpacingTokens.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50.w,
              height: 5.h,
              decoration: BoxDecoration(
                color: colors.borderStrong,
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s24),
            AppText(
              text: AppStrings.loungeLocation.tr(),
              fontSize: AppTypographyTokens.sectionHeadingSize,
              fontWeight: FontWeight.bold,
              color: colors.ink,
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: loungeName,
              fontSize: AppTypographyTokens.bodySize,
              fontWeight: FontWeight.w600,
              color: colors.accentText,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacingTokens.s24),
            isValidLocationUrl(mapsLink)
                ? Container(
                    padding: EdgeInsets.all(AppSpacingTokens.s16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: colors.border),
                    ),
                    child: QrImageView(
                      data: mapsLink.trim(),
                      version: QrVersions.auto,
                      size: 200.w,
                      gapless: false,
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: AppSpacingTokens.s32,
                    ),
                    child: AppText(
                      text: AppStrings.directionsCoordinatesUnavailable.tr(),
                      fontSize: AppTypographyTokens.bodySize,
                      color: colors.inkSecondary,
                      textAlign: TextAlign.center,
                    ),
                  ),
            const SizedBox(height: AppSpacingTokens.s24),
            AppText(
              text: AppStrings.scanDirections.tr(),
              fontSize: AppTypographyTokens.captionSize,
              color: colors.inkSecondary,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacingTokens.s20),
            AppButton(
              content: ButtonContent(
                label: AppStrings.close.tr().toUpperCase(),
              ),
              behavior: ButtonBehavior.tap(onTap: () => Navigator.pop(context)),
              buttonConfig: ButtonConfig(
                height: 46.h,
                backgroundColor: colors.surfaceSubtle,
                borderColor: colors.border,
                isOutlined: true,
                borderRadius: 999,
                textStyle: TextStyle(
                  color: colors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: AppTypographyTokens.labelSize,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
