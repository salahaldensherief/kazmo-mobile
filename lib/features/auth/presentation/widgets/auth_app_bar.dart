import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/play_spot_theme.dart';
import 'package:playspot/art_core/widgets/animations/play_spot_entrance.dart';
import 'package:playspot/art_core/widgets/buttons/back_button_widget.dart';
import 'package:playspot/art_core/widgets/buttons/language_toggle_widget.dart';
import 'package:playspot/art_core/widgets/logo/logo_widget.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class AuthAppBar extends StatelessWidget {
  const AuthAppBar({
    super.key,
    this.title,
    this.subTitle,
    this.showBackButton = true,
    this.showLanguageToggle = true,
  });

  final String? title;
  final String? subTitle;
  final bool showBackButton;
  final bool showLanguageToggle;

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final colors = PlaySpotColors.of(context);
    final canPop = showBackButton && context.canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: colors.isDark
          ? SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
              systemNavigationBarColor: colors.canvas,
              systemNavigationBarIconBrightness: Brightness.light,
            )
          : SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.dark,
              statusBarBrightness: Brightness.light,
              systemNavigationBarColor: colors.canvas,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacingTokens.s16,
            AppSpacingTokens.s12,
            AppSpacingTokens.s16,
            AppSpacingTokens.s4,
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (canPop)
                    const BackButtonWidget()
                  else
                    const SizedBox(width: AppSpacingTokens.s48),
                  if (showLanguageToggle)
                    const LanguageToggleWidget(isCompact: true)
                  else
                    const SizedBox(width: AppSpacingTokens.s48),
                ],
              ),
              const SizedBox(height: AppSpacingTokens.s16),
              PlaySpotEntrance(
                offsetY: 10,
                child: Column(
                  children: [
                    LogoWidget(showWordmark: false, width: 62.w),
                    const SizedBox(height: AppSpacingTokens.s16),
                    AppText(
                      text: title ?? AppStrings.createAnAcc.tr(),
                      textAlign: TextAlign.center,
                      fontSize: AppTypographyTokens.featureTitleSize,
                      fontWeight: FontWeight.w900,
                      color: colors.ink,
                    ),
                    if (subTitle case final String resolvedSub
                        when resolvedSub.isNotEmpty) ...[
                      const SizedBox(height: AppSpacingTokens.s4),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacingTokens.s12,
                        ),
                        child: AppText(
                          text: resolvedSub,
                          textAlign: TextAlign.center,
                          fontSize: AppTypographyTokens.bodySize,
                          fontWeight: FontWeight.w500,
                          color: colors.inkSecondary,
                          maxLines: 2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
