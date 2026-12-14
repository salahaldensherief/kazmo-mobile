import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class LanguageToggleWidget extends StatelessWidget {
  final bool isCompact;

  const LanguageToggleWidget({super.key, this.isCompact = false});

  @override
  Widget build(BuildContext context) {
    final localeCubit = context.read<LocaleCubit?>();
    if (localeCubit == null) return const SizedBox.shrink();
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<LocaleCubit, Locale>(
      bloc: localeCubit,
      buildWhen: (prev, curr) => prev.languageCode != curr.languageCode,
      builder: (context, currentLocale) {
        final isArabic = currentLocale.languageCode == 'ar';
        final targetLanguageLabel = isArabic
            ? 'EN'
            : (isCompact ? 'ع' : 'عربي');

        return Semantics(
          button: true,
          label: isArabic ? 'Switch to English' : 'التبديل للعربية',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                context.read<LocaleCubit>().toggleLocale(context);
              },
              borderRadius: AppRadiusTokens.pillBorderRadius,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppComponentTokens.minHitTarget,
                  minHeight: AppComponentTokens.minHitTarget,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacingTokens.s12,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: AppRadiusTokens.pillBorderRadius,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.language_rounded,
                          size: 16,
                          color: tokens.ink,
                        ),
                        const SizedBox(width: AppSpacingTokens.s4),
                        AppText(
                          text: targetLanguageLabel,
                          variant: AppTextVariant.label,
                          fontWeight: FontWeight.w600,
                          color: tokens.ink,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
