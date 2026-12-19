import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';

class LoungeDetailPanel extends StatelessWidget {
  final String titleKey;
  final IconData icon;
  final Widget child;
  final bool collapsible;

  const LoungeDetailPanel({
    super.key,
    required this.titleKey,
    required this.icon,
    required this.child,
    this.collapsible = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final titleStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
      color: colors.ink,
      fontWeight: FontWeight.w700,
    );
    return Container(
      padding: collapsible
          ? EdgeInsets.zero
          : const EdgeInsets.all(AppSpacingTokens.s16),
      margin: const EdgeInsets.only(bottom: AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
        border: Border.all(color: colors.border),
        boxShadow: AppElevationTokens.shadowCard,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: colors.ink),
        child: collapsible
            ? _buildCollapsible(context, colors, titleStyle)
            : _buildExpanded(colors, titleStyle),
      ),
    );
  }

  Widget _buildCollapsible(
    BuildContext context,
    AppColorTokens colors,
    TextStyle? titleStyle,
  ) => Theme(
    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(
          horizontal: AppSpacingTokens.s12,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacingTokens.s12,
          0,
          AppSpacingTokens.s12,
          AppSpacingTokens.s12,
        ),
        iconColor: colors.accent,
        collapsedIconColor: colors.ink2,
        leading: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(AppRadiusTokens.control),
          ),
          child: Icon(icon, size: 18, color: colors.accent),
        ),
        title: AppText(text: titleKey.tr(), style: titleStyle),
        children: [child],
      ),
    ),
  );

  Widget _buildExpanded(AppColorTokens colors, TextStyle? titleStyle) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacingTokens.s8),
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadiusTokens.control),
            ),
            child: Icon(icon, size: 16, color: colors.accent),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          Expanded(
            child: OpticalRowLabel(
              child: AppText(text: titleKey.tr(), style: titleStyle),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacingTokens.s8),
      child,
    ],
  );
}
