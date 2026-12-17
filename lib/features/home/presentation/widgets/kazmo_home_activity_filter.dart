import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/home/data/models/category_model.dart';

class KazmoHomeActivityFilter extends StatelessWidget {
  final List<CategoryModel> categories;
  final List<String> selectedCategoryIds;
  final bool isArabic;
  final ValueChanged<List<String>> onChanged;

  const KazmoHomeActivityFilter({
    super.key,
    required this.categories,
    required this.selectedCategoryIds,
    required this.isArabic,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final count = selectedCategoryIds.length;
    final label = AppStrings.filterByActivity.tr();
    return AppButton(
      variant: count > 0
          ? AppButtonVariant.primary
          : AppButtonVariant.secondary,
      content: ButtonContent(
        label: count > 0 ? '$label ($count)' : label,
        icon: const Icon(Icons.tune_rounded),
      ),
      behavior: ButtonBehavior.tap(onTap: () => _open(context)),
    );
  }

  Future<void> _open(BuildContext context) async {
    final selected = selectedCategoryIds.toSet();
    final applied = await showModalBottomSheet<List<String>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => SafeArea(
          top: false,
          child: FractionallySizedBox(
            heightFactor: 0.75,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacingTokens.s16),
                  child: AppText(
                    text: AppStrings.homeActivityFilter.tr(),
                    variant: AppTextVariant.subheading,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return CheckboxListTile(
                        value: selected.contains(category.id),
                        title: AppText(
                          text: _localizedCategoryName(category, isArabic),
                        ),
                        onChanged: (checked) => setState(() {
                          if (checked == true) {
                            selected.add(category.id);
                          } else {
                            selected.remove(category.id);
                          }
                        }),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacingTokens.s16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppButton(
                        content: ButtonContent(label: AppStrings.done.tr()),
                        behavior: ButtonBehavior.tap(
                          onTap: () =>
                              Navigator.of(context).pop(selected.toList()),
                        ),
                      ),
                      if (selected.isNotEmpty)
                        AppButton(
                          variant: AppButtonVariant.secondary,
                          content: ButtonContent(
                            label: AppStrings.resetActivityFilter.tr(),
                          ),
                          behavior: ButtonBehavior.tap(
                            onTap: () => Navigator.of(context).pop(<String>[]),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (context.mounted && applied != null) onChanged(applied);
  }

  static String _localizedCategoryName(CategoryModel category, bool isArabic) {
    final raw = category.getName(isArabic).trim();
    if (!isArabic) return raw;
    const keyMap = <String, String>{
      'football': AppStrings.activityFootball,
      'fighting': AppStrings.activityFighting,
      'racing': AppStrings.activityRacing,
      'shooter': AppStrings.activityShooter,
      'sports': AppStrings.activitySports,
      'billiard': AppStrings.activityBilliard,
      'billiard / pool': AppStrings.activityBilliard,
      'pool': AppStrings.activityBilliard,
      'adventure': AppStrings.activityAdventure,
      'board games': AppStrings.activityBoardGames,
      'table tennis': AppStrings.activityTableTennis,
      'foosball': AppStrings.activityFoosball,
      'foosball (table football)': AppStrings.activityFoosball,
      'bowling': AppStrings.activityBowling,
      'karaoke': AppStrings.activityKaraoke,
      'darts': AppStrings.activityDarts,
      'arcade': AppStrings.activityArcade,
      'arcade machines': AppStrings.activityArcade,
    };
    final key = keyMap[raw.toLowerCase()];
    return key != null ? key.tr() : raw;
  }
}
