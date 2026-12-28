import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../text/app_text.dart';

/// Responsive booking summary shared by booking status surfaces
/// (booking pending, booking rejected and my bookings).
///
/// Every label and value is supplied by the caller: this widget never derives,
/// recalculates or reformats a figure.
class KazmoMetaGrid extends StatelessWidget {
  final List<(String label, String value)> items;

  const KazmoMetaGrid({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final cells = items.take(3).toList(growable: false);
    if (cells.isEmpty) return const SizedBox.shrink();

    return Container(
      key: const ValueKey('kazmo-meta-grid'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: AppRadiusTokens.controlBorderRadius,
        border: Border.all(color: tokens.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth / cells.length <
              MediaQuery.textScalerOf(
                    context,
                  ).scale(AppTypographyTokens.overlineSize) *
                  9;
          if (stacked) {
            return Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: TableBorder(
                horizontalInside: BorderSide(color: tokens.border),
              ),
              children: [
                for (final (label, value) in cells)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacingTokens.s12),
                        child: AppText(
                          text: label,
                          variant: AppTextVariant.overline,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink2,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacingTokens.s12),
                        child: AppText(
                          text: value,
                          variant: AppTextVariant.bodyStrong,
                          color: tokens.ink,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
              ],
            );
          }
          return Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: AppSpacingTokens.s12,
            ),
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.top,
              border: TableBorder(
                verticalInside: BorderSide(color: tokens.border),
              ),
              children: [
                TableRow(
                  children: [
                    for (final (label, _) in cells)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppSpacingTokens.s8,
                          0,
                          AppSpacingTokens.s8,
                          AppSpacingTokens.s8,
                        ),
                        child: AppText(
                          text: label,
                          variant: AppTextVariant.overline,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink2,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
                TableRow(
                  children: [
                    for (final (_, value) in cells)
                      Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpacingTokens.s8,
                        ),
                        child: AppText(
                          text: value,
                          variant: AppTextVariant.bodyStrong,
                          color: tokens.ink,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
