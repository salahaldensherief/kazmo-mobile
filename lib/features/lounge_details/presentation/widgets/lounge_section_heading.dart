import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

/// Shared KAZMO section heading for the lounge details surfaces.
class LoungeSectionHeading extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const LoungeSectionHeading({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final action = trailing;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacingTokens.s12),
      child: Row(
        children: [
          Expanded(
            child: AppText(
              text: title,
              variant: AppTextVariant.subheading,
              fontWeight: FontWeight.w600,
              color: tokens.ink,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            action,
          ],
        ],
      ),
    );
  }
}
