import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';

class RoomSpec extends StatelessWidget {
  final IconData icon;
  final String value;
  const RoomSpec({super.key, required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    final colors = AppColorTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: colors.ink2),
        const SizedBox(width: AppSpacingTokens.s4),
        Flexible(
          child: OpticalRowLabel(
            child: AppText(
              text: value,
              variant: AppTextVariant.caption,
              color: colors.ink2,
            ),
          ),
        ),
      ],
    );
  }
}
