import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

/// Three-column Date / Time / Duration strip shared by booking status surfaces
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
      child: Row(
        children: [
          for (var index = 0; index < cells.length; index++)
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(AppSpacingTokens.s8),
                decoration: index == cells.length - 1
                    ? null
                    : BoxDecoration(
                        border: BorderDirectional(
                          end: BorderSide(color: tokens.border),
                        ),
                      ),
                child: _MetaCell(
                  label: cells[index].$1,
                  value: cells[index].$2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetaCell extends StatelessWidget {
  final String label;
  final String value;

  const _MetaCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: label,
          variant: AppTextVariant.overline,
          fontWeight: FontWeight.w700,
          color: tokens.ink2,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacingTokens.s4),
        AppText(
          text: value,
          variant: AppTextVariant.bodyStrong,
          color: tokens.ink,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
