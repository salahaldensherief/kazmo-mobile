import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_component_tokens.dart';
import '../../../../art_core/theme/app_elevation_tokens.dart';
import '../tournaments_feed/tournaments_feed_cubit.dart';
import '../tournaments_feed/tournaments_feed_state.dart';

/// End icon actions (Filter + History) for [TournamentsFeedScreen]'s app bar.
class TournamentsFeedAppBarActions extends StatelessWidget {
  final VoidCallback onFilterTap;
  final VoidCallback onHistoryTap;

  const TournamentsFeedAppBarActions({
    super.key,
    required this.onFilterTap,
    required this.onHistoryTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BlocSelector<TournamentsFeedCubit, TournamentsFeedState, bool>(
          selector: (state) =>
              state.selectedStatus != null || state.selectedGame != null,
          builder: (context, hasActiveFilter) => _CircleIconAction(
            icon: TablerIcons.adjustments_horizontal,
            tooltip: AppStrings.filterTournaments.tr(),
            active: hasActiveFilter,
            onTap: onFilterTap,
          ),
        ),
        _CircleIconAction(
          icon: TablerIcons.history,
          tooltip: AppStrings.myTournamentHistory.tr(),
          onTap: onHistoryTap,
        ),
      ],
    );
  }
}

class _CircleIconAction extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const _CircleIconAction({
    required this.icon,
    required this.tooltip,
    this.active = false,
    required this.onTap,
  });

  @override
  State<_CircleIconAction> createState() => _CircleIconActionState();
}

class _CircleIconActionState extends State<_CircleIconAction> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return FocusableActionDetector(
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      child: Tooltip(
        message: widget.tooltip,
        child: Semantics(
          button: true,
          label: widget.tooltip,
          child: InkResponse(
            onTap: widget.onTap,
            radius: AppComponentTokens.minHitTarget / 2,
            child: SizedBox(
              width: AppComponentTokens.minHitTarget,
              height: AppComponentTokens.minHitTarget,
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: AppComponentTokens.iconButtonLarge,
                      height: AppComponentTokens.iconButtonLarge,
                      decoration: BoxDecoration(
                        color: widget.active
                            ? tokens.accentSoft
                            : tokens.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.active ? tokens.accent : tokens.border,
                        ),
                        boxShadow: _focused
                            ? AppElevationTokens.focusRing(tokens)
                            : null,
                      ),
                      child: Icon(
                        widget.icon,
                        size: 18,
                        color: widget.active ? tokens.accent : tokens.ink,
                      ),
                    ),
                    if (widget.active)
                      PositionedDirectional(
                        top: -1,
                        end: -1,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: tokens.accent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: tokens.canvas,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
