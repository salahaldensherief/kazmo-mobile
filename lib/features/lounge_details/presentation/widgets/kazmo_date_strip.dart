import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/app_motion_tokens.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

/// Five equal-width date chips. The active chip carries the accent fill and the
/// inactive chips stay flat on `surface` with a 1 px `borderControl` border.
class KazmoDateStrip extends StatelessWidget {
  final List<DateTime> dates;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelected;

  const KazmoDateStrip({
    super.key,
    required this.dates,
    required this.selectedDate,
    required this.onSelected,
  });

  static bool isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  @override
  Widget build(BuildContext context) {
    final localeCode = context.locale.languageCode;
    return Row(
      children: [
        for (var index = 0; index < dates.length; index++) ...[
          if (index > 0) const SizedBox(width: AppSpacingTokens.s8),
          Expanded(
            child: _KazmoDateChip(
              date: dates[index],
              localeCode: localeCode,
              selected: isSameDay(dates[index], selectedDate),
              onTap: () => onSelected(dates[index]),
            ),
          ),
        ],
      ],
    );
  }
}

class _KazmoDateChip extends StatelessWidget {
  final DateTime date;
  final String localeCode;
  final bool selected;
  final VoidCallback onTap;

  const _KazmoDateChip({
    required this.date,
    required this.localeCode,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final weekday = DateFormat('EEE', localeCode).format(date);
    final dayNumber = DateFormat('d', 'en').format(date);
    final foreground = selected ? tokens.onAccent : tokens.ink;
    final secondary = selected ? tokens.onAccent : tokens.ink2;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadiusTokens.controlBorderRadius,
          child: AnimatedContainer(
            duration: AppMotionTokens.resolveDuration(
              context,
              AppMotionTokens.standard,
            ),
            curve: AppMotionTokens.standardCurve,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacingTokens.s4,
              vertical: AppSpacingTokens.s12,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: selected
                    ? [tokens.accent, tokens.accentPress]
                    : [tokens.surfaceRaised, tokens.surface],
              ),
              borderRadius: AppRadiusTokens.controlBorderRadius,
              border: Border.all(
                color: selected
                    ? Color.alphaBlend(
                        tokens.onAccent.withValues(alpha: .26),
                        tokens.accent,
                      )
                    : tokens.borderControl,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: weekday,
                  variant: AppTextVariant.overline,
                  fontWeight: FontWeight.w600,
                  color: secondary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppText(
                    text: dayNumber,
                    variant: AppTextVariant.subheading,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
