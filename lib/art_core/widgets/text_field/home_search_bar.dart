import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../app_strings.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_optical_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';

typedef KazmoSearchField = HomeSearchBar;

class HomeSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? hint;
  final bool readOnly;
  final VoidCallback? onTap;
  final VoidCallback? onFilterTap;

  const HomeSearchBar({
    super.key,
    this.controller,
    this.onChanged,
    this.hint,
    this.readOnly = false,
    this.onTap,
    this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final ownController = controller;
    final field = Container(
      height: 48,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: Border.all(color: tokens.borderControl),
      ),
      child: Row(
        children: [
          const SizedBox(width: AppSpacingTokens.s16),
          Icon(Icons.search_rounded, size: 18, color: tokens.ink2),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Transform.translate(
              offset: Offset(
                0,
                AppOpticalTokens.renderedCapCentreOffset(
                  context: context,
                  label: hint ?? AppStrings.search.tr(),
                  fontSize: AppTypographyTokens.labelSize,
                  fontWeight: AppTypographyTokens.labelWeight,
                ),
              ),
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                readOnly: readOnly,
                onTap: onTap,
                style: AppTypographyTokens.label(color: tokens.ink),
                cursorColor: tokens.accent,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: hint ?? AppStrings.search.tr(),
                  hintStyle: AppTypographyTokens.label(color: tokens.inkMuted),
                ),
              ),
            ),
          ),
          if (ownController != null)
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: ownController,
              builder: (context, value, child) {
                if (value.text.isEmpty) return const SizedBox.shrink();
                return IconButton(
                  onPressed: () => ownController.clear(),
                  icon: Icon(Icons.close_rounded, size: 18, color: tokens.ink2),
                );
              },
            ),
          if (onFilterTap != null) ...[
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Semantics(
                button: true,
                label: MaterialLocalizations.of(context).searchFieldLabel,
                child: InkResponse(
                  onTap: onFilterTap,
                  radius: 24,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: tokens.accentSoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          size: 16,
                          color: tokens.accent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ] else
            const SizedBox(width: AppSpacingTokens.s16),
        ],
      ),
    );
    return field;
  }
}
