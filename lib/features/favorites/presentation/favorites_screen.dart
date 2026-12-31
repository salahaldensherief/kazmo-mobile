import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/helper/screens_size_handler.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/cards/lounge_card.dart';
import 'package:kazmo/art_core/widgets/layout/app_refresh_indicator.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:kazmo/art_core/widgets/shimmer/base_shimmer.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

import 'favorites_cubit.dart';
import 'favorites_state.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    context.read<FavoritesCubit>().getFavoriteLounges();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Column(
          children: [
            BlocBuilder<FavoritesCubit, FavoritesState>(
              buildWhen: (prev, curr) =>
                  prev.status != curr.status ||
                  prev.favoriteLounges.length != curr.favoriteLounges.length,
              builder: (context, state) {
                return KazmoAppBar(
                  title: AppStrings.favoritesTitle.tr(),
                  end: AppText(
                    text: '${state.favoriteLounges.length}',
                    variant: AppTextVariant.caption,
                    color: tokens.inkMuted,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                );
              },
            ),
            Expanded(
              child: AppRefreshIndicator(
                onRefresh: () =>
                    context.read<FavoritesCubit>().getFavoriteLounges(),
                child: BlocConsumer<FavoritesCubit, FavoritesState>(
                  listenWhen: (previous, current) =>
                      current.removed != null ||
                      (current.errorMessage != null &&
                          current.status != FavoritesStatus.failure),
                  listener: (context, state) {
                    final removed = state.removed;
                    final cubit = context.read<FavoritesCubit>();
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: AppText(
                            text: removed == null
                                ? AppStrings.somethingWentWrong.tr()
                                : '${AppStrings.removedFromFavorites.tr()} — ${removed.name}',
                          ),
                          action: removed == null
                              ? null
                              : SnackBarAction(
                                  label: AppStrings.undo.tr(),
                                  onPressed: () async {
                                    if (!cubit.isClosed &&
                                        !cubit.isFavorite(removed.id)) {
                                      await cubit.toggleFavorite(
                                        removed.id,
                                        removed,
                                      );
                                    }
                                  },
                                ),
                        ),
                      );
                  },
                  buildWhen: (prev, curr) =>
                      prev.status != curr.status ||
                      prev.favoriteLounges != curr.favoriteLounges,
                  builder: (context, state) {
                    if (state.status == FavoritesStatus.loading) {
                      return const _FavoritesLoadingGrid();
                    }
                    if (state.status == FavoritesStatus.failure) {
                      return Padding(
                        padding: const EdgeInsets.all(AppSpacingTokens.s16),
                        child: AppStateView.error(
                          title: AppStrings.favoritesLoadError.tr(),
                          onRetry: () => context
                              .read<FavoritesCubit>()
                              .getFavoriteLounges(),
                        ),
                      );
                    }
                    if (state.favoriteLounges.isEmpty) {
                      return LayoutBuilder(
                        builder: (context, constraints) =>
                            SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(
                                    AppSpacingTokens.s16,
                                  ),
                                  child: Center(
                                    child: AppStateView.empty(
                                      title: AppStrings.favoritesEmptyTitle
                                          .tr(),
                                      subtitle: AppStrings
                                          .favoritesEmptyDescription
                                          .tr(),
                                      icon: Icons.favorite_border_rounded,
                                      actionLabel: AppStrings.discoverLounges
                                          .tr(),
                                      onAction: () => context.goNamed(
                                        RouterKeys.home,
                                        extra: 0,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      );
                    }

                    final grid = _favoritesGrid(context);
                    final open = state.favoriteLounges
                        .where((lounge) => lounge.isOpen)
                        .toList();
                    final closed = state.favoriteLounges
                        .where((lounge) => !lounge.isOpen)
                        .toList();
                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        for (final (title, lounges) in [
                          (AppStrings.openNow.tr(), open),
                          (AppStrings.closed.tr(), closed),
                        ])
                          if (lounges.isNotEmpty) ...[
                            if (open.isNotEmpty && closed.isNotEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.fromSTEB(
                                    AppSpacingTokens.s16,
                                    AppSpacingTokens.s16,
                                    AppSpacingTokens.s16,
                                    AppSpacingTokens.s8,
                                  ),
                                  child: AppText(
                                    text: title,
                                    variant: AppTextVariant.subheading,
                                    color: tokens.ink,
                                  ),
                                ),
                              ),
                            SliverPadding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                AppSpacingTokens.s16,
                                open.isEmpty || closed.isEmpty
                                    ? AppSpacingTokens.s16
                                    : 0,
                                AppSpacingTokens.s16,
                                AppSpacingTokens.s8,
                              ),
                              sliver: SliverGrid.builder(
                                gridDelegate: grid,
                                itemCount: lounges.length,
                                itemBuilder: (context, index) {
                                  final lounge = lounges[index];
                                  final heroTag = 'lounge_${lounge.id}_fav';
                                  return LoungeCard(
                                    lounge: lounge,
                                    heroTag: heroTag,
                                    compact: grid.crossAxisCount > 1,
                                    onTap: () => context.pushNamed(
                                      RouterKeys.loungeDetails,
                                      extra: {
                                        'lounge': lounge,
                                        'heroTag': heroTag,
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppSpacingTokens.s16),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

SliverGridDelegateWithFixedCrossAxisCount _favoritesGrid(BuildContext context) {
  final columns = DeviceTypeHelper.gridColumnCount(
    context,
    textScale: MediaQuery.textScalerOf(context).scale(1),
  );
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    crossAxisSpacing: AppSpacingTokens.s12,
    mainAxisSpacing: AppSpacingTokens.s12,
    mainAxisExtent: columns == 1
        ? AppComponentTokens.favoriteCardHeight
        : AppComponentTokens.compactFavoriteCardHeight,
  );
}

class _FavoritesLoadingGrid extends StatelessWidget {
  const _FavoritesLoadingGrid();

  @override
  Widget build(BuildContext context) {
    final grid = _favoritesGrid(context);
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      gridDelegate: grid,
      itemCount: 4,
      itemBuilder: (_, _) => const BaseShimmer(
        width: double.infinity,
        height: double.infinity,
        borderRadius: AppRadiusTokens.card,
      ),
    );
  }
}
