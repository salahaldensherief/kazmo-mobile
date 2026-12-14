import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../features/favorites/presentation/favorites_cubit.dart';
import '../../../features/favorites/presentation/favorites_state.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';

class LoungeFavoriteButton extends StatelessWidget {
  final String loungeId;
  const LoungeFavoriteButton({super.key, required this.loungeId});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BlocSelector<FavoritesCubit, FavoritesState, bool>(
      selector: (state) => state.favoriteIds.contains(loungeId),
      builder: (context, isFavorite) {
        return SizedBox(
          width: AppComponentTokens.minHitTarget,
          height: AppComponentTokens.minHitTarget,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () =>
                  context.read<FavoritesCubit>().toggleFavorite(loungeId),
              child: Center(
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.48)
                        : Colors.white.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFavorite
                        ? tokens.danger
                        : (isDark ? Colors.white : tokens.ink2),
                    size: 15,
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
