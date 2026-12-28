import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

/// Shared row heights keep figures aligned even when only one label wraps.
class CheckoutValuePair extends StatelessWidget {
  const CheckoutValuePair({
    super.key,
    required this.firstLabel,
    required this.firstValue,
    required this.secondLabel,
    required this.secondValue,
  });
  final String firstLabel;
  final Widget firstValue;
  final String secondLabel;
  final Widget secondValue;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Table(
      border: TableBorder(verticalInside: BorderSide(color: colors.border)),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          children: [
            for (final label in [firstLabel, secondLabel])
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s8,
                  0,
                  AppSpacingTokens.s8,
                  AppSpacingTokens.s8,
                ),
                child: AppText(
                  text: label,
                  variant: AppTextVariant.label,
                  color: colors.ink2,
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
        TableRow(
          children: [
            for (final value in [firstValue, secondValue])
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacingTokens.s8,
                ),
                child: Center(
                  child: FittedBox(fit: BoxFit.scaleDown, child: value),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
