import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';
import 'package:playspot/art_core/theme/play_spot_theme.dart';
import '../buttons/app_button.dart';
import '../buttons/res/button_behavior.dart';
import '../buttons/res/button_content.dart';
import '../buttons/res/button_style_config.dart';
import '../text/app_text.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAllTap;
  final String? seeAllText;
  final bool compact;
  const SectionHeader({
    super.key,
    required this.title,
    this.onSeeAllTap,
    this.seeAllText,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleCubit>();
    final colors = PlaySpotColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: compact ? AppSpacingTokens.s8 : AppSpacingTokens.s12,
      ),
      child: Row(
        children: [
          Expanded(
            child: AppText(
              text: title.tr(),
              fontSize: compact
                  ? AppTypographyTokens.titleSize
                  : AppTypographyTokens.headingSize,
              fontWeight: FontWeight.bold,
              color: colors.ink,
            ),
          ),
          if (onSeeAllTap != null) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            AppButton(
              content: ButtonContent(
                label: (seeAllText ?? AppStrings.seeAll).tr(),
                icon: Icon(
                  Icons.arrow_forward_ios,
                  size: 12,
                  color: colors.accent,
                ),
              ),
              behavior: ButtonBehavior.tap(onTap: onSeeAllTap),
              buttonConfig: ButtonConfig(
                width: 112,
                height: 48 * MediaQuery.textScalerOf(context).scale(1),
                textStyle: TextStyle(
                  fontSize: AppTypographyTokens.captionSize,
                  fontWeight: FontWeight.w600,
                  color: colors.accentText,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
