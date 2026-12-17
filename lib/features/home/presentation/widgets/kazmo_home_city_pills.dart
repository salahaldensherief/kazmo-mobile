import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/chips/play_spot_filter_pill.dart';

class KazmoHomeCityPills extends StatelessWidget {
  final List<Map<String, dynamic>> cities;
  final String? selectedCity;
  final bool isManualCitySelection;
  final ValueChanged<String?> onSelected;
  final VoidCallback onEnableAutoCity;

  const KazmoHomeCityPills({
    super.key,
    required this.cities,
    required this.selectedCity,
    required this.isManualCitySelection,
    required this.onSelected,
    required this.onEnableAutoCity,
  });

  @override
  Widget build(BuildContext context) {
    final showAutoPill = isManualCitySelection;
    final itemCount = cities.length + 1 + (showAutoPill ? 1 : 0);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s8,
        AppSpacingTokens.s16,
        0,
      ),
      child: SizedBox(
        height: AppComponentTokens.minHitTarget,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: itemCount,
          separatorBuilder: (context, index) =>
              const SizedBox(width: AppSpacingTokens.s8),
          itemBuilder: (context, index) {
            if (showAutoPill && index == 0) {
              return PlaySpotFilterPill(
                label: AppStrings.automaticCity.tr(),
                icon: Icons.my_location_rounded,
                variant: PlaySpotFilterPillVariant.accentSoft,
                onTap: onEnableAutoCity,
              );
            }
            final cityIndex = showAutoPill ? index - 1 : index;
            if (cityIndex == 0) {
              return PlaySpotFilterPill(
                label: AppStrings.all.tr(),
                selected: selectedCity == null,
                onTap: () => onSelected(null),
              );
            }
            final city = cities[cityIndex - 1]['city']?.toString() ?? '';
            return PlaySpotFilterPill(
              label: city,
              selected: selectedCity == city,
              onTap: () => onSelected(city),
            );
          },
        ),
      ),
    );
  }
}
