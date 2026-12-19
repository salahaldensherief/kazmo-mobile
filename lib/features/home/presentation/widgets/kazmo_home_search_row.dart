import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text_field/home_search_bar.dart';
import 'package:playspot/features/notifications/presentation/notifications_cubit.dart';
import 'package:playspot/features/notifications/presentation/notifications_state.dart';

class KazmoHomeSearchRow extends StatelessWidget {
  final VoidCallback onSearchTap;

  static const double _notificationButtonSize =
      AppComponentTokens.searchIconButton;

  const KazmoHomeSearchRow({super.key, required this.onSearchTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s12,
        AppSpacingTokens.s16,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: HomeSearchBar(
              readOnly: true,
              hint: AppStrings.searchLoungesHint.tr(),
              onTap: onSearchTap,
              onFilterTap: onSearchTap,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          const _NotificationButton(size: _notificationButtonSize),
        ],
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  final double size;

  const _NotificationButton({required this.size});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: AppStrings.notifications.tr(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.pushNamed(RouterKeys.notifications),
          borderRadius: AppRadiusTokens.controlBorderRadius,
          child: SizedBox(
            width: AppComponentTokens.minHitTarget,
            height: AppComponentTokens.minHitTarget,
            child: Center(
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: AppRadiusTokens.controlBorderRadius,
                  border: Border.all(color: tokens.border),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 20,
                      color: tokens.ink,
                    ),
                    BlocBuilder<NotificationsCubit, NotificationsState>(
                      buildWhen: (previous, current) =>
                          previous.unreadCount != current.unreadCount,
                      builder: (context, state) {
                        if (state.unreadCount <= 0) {
                          return const SizedBox.shrink();
                        }
                        return PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: tokens.danger,
                              shape: BoxShape.circle,
                              border: Border.all(color: tokens.surface),
                            ),
                          ),
                        );
                      },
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
