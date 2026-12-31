import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/repositories/favorites_repository.dart';
import 'favorites_state.dart';

class FavoritesCubit extends Cubit<FavoritesState> {
  final FavoritesRepository _repository;
  final _pending = <String>{};
  int _revision = 0;
  bool _reloadList = false;
  bool _reloadIds = false;

  FavoritesCubit(this._repository) : super(const FavoritesState()) {
    getFavoriteIds();
  }

  Future<void> getFavoriteIds() async {
    if (isClosed) return;
    if (_reloadList) return;
    _reloadIds = true;
    if (_pending.isNotEmpty) return;
    final request = ++_revision;
    final result = await _repository.getFavoriteIds();
    if (isClosed || request != _revision) return;
    _reloadIds = false;
    result.fold(
      (failure) => null,
      (ids) => emit(state.copyWith(favoriteIds: ids)),
    );
  }

  Future<void> getFavoriteLounges() async {
    if (isClosed) return;
    _reloadList = true;
    if (_pending.isNotEmpty) return;
    final request = ++_revision;
    emit(state.copyWith(status: FavoritesStatus.loading));
    final result = await _repository.getFavorites();
    if (isClosed || request != _revision) return;
    _reloadList = false;
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: FavoritesStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (lounges) {
        _reloadIds = false;
        emit(
          state.copyWith(
            status: FavoritesStatus.success,
            favoriteLounges: lounges,
            favoriteIds: lounges.map((l) => l.id).toList(),
          ),
        );
      },
    );
  }

  Future<void> toggleFavorite(String loungeId, [dynamic lounge]) async {
    if (isClosed || !_pending.add(loungeId)) return;
    _revision++;
    final removing = isFavorite(loungeId);
    final ids = [...state.favoriteIds];
    final lounges = [...state.favoriteLounges];
    final index = lounges.indexWhere((l) => l.id == loungeId);
    final removed = index < 0 ? null : lounges[index];
    if (removing) {
      ids.remove(loungeId);
      lounges.removeWhere((l) => l.id == loungeId);
    } else {
      ids.add(loungeId);
      if (lounge != null && index < 0) lounges.add(lounge);
    }
    emit(state.copyWith(favoriteIds: ids, favoriteLounges: lounges));

    final result = removing
        ? await _repository.removeFavorite(loungeId)
        : await _repository.addFavorite(loungeId);
    _pending.remove(loungeId);
    if (isClosed) return;

    result.fold(
      (failure) {
        // Another lounge may have changed while this write was pending.
        final currentIds = [...state.favoriteIds];
        final currentLounges = [...state.favoriteLounges];
        if (removing) {
          currentIds.add(loungeId);
          if (removed != null) {
            currentLounges.insert(
              index.clamp(0, currentLounges.length),
              removed,
            );
          }
        } else {
          currentIds.remove(loungeId);
          currentLounges.removeWhere((l) => l.id == loungeId);
        }
        emit(
          state.copyWith(
            favoriteIds: currentIds,
            favoriteLounges: currentLounges,
            errorMessage: failure.message,
          ),
        );
      },
      (_) {
        if (removing && removed != null) {
          emit(state.copyWith(removed: removed));
        } else if (!removing &&
            lounge == null &&
            state.status == FavoritesStatus.success) {
          _reloadList = true;
        }
      },
    );
    if (_pending.isEmpty) {
      if (_reloadList) {
        await getFavoriteLounges();
      } else if (_reloadIds) {
        await getFavoriteIds();
      }
    }
  }

  bool isFavorite(String loungeId) => state.favoriteIds.contains(loungeId);
}
