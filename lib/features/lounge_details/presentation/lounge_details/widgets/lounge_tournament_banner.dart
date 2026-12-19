import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/features/tournaments/domain/entities/tournament_entity.dart';

class LoungeTournamentBanner extends StatelessWidget {
  final TournamentEntity tournament;
  const LoungeTournamentBanner({super.key, required this.tournament});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final actionColor = colors.isDark ? colors.secondaryAccent : colors.accent;
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacingTokens.s16,
          vertical: AppSpacingTokens.s8,
        ),
        padding: const EdgeInsets.all(AppSpacingTokens.s16),
        decoration: BoxDecoration(
          color: colors.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppRadiusTokens.control),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(
              text: tournament.title,
              style: TextStyle(fontWeight: FontWeight.bold, color: colors.ink),
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text:
                  '${tournament.game} · ${tournament.entryFee} ${AppStrings.egp.tr()}',
              style: TextStyle(color: colors.ink2),
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            AppButton(
              content: ButtonContent(label: AppStrings.tournamentDetails.tr()),
              behavior: ButtonBehavior.tap(
                onTap: () => context.pushNamed(
                  RouterKeys.tournamentDetails,
                  pathParameters: {'id': tournament.id},
                ),
              ),
              buttonConfig: ButtonConfig.outlined(
                height: 48 * MediaQuery.textScalerOf(context).scale(1),
                borderColor: actionColor,
                textStyle: AppTypographyTokens.body().copyWith(
                  fontWeight: FontWeight.w600,
                  color: actionColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
