import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:tmdb_filmes/core/domain/tmdb_rating.dart';
import 'package:tmdb_filmes/core/errors/app_exception.dart';
import 'package:tmdb_filmes/data/models/auth_session.dart';
import 'package:tmdb_filmes/data/models/movie.dart';
import 'package:tmdb_filmes/data/repositories/tmdb_repository.dart';
import 'package:tmdb_filmes/state/auth_controller.dart';

class MovieActionsController extends ChangeNotifier {
  MovieActionsController(this._repository, this._auth) {
    _knownSessionId = _auth.session?.sessionId;
    _auth.addListener(_handleAuth);
  }

  final TmdbRepository _repository;
  final AuthController _auth;

  final Set<int> _favorites = {};
  final Map<int, double> _ratings = {};
  final Set<int> _busy = {};
  final Set<int> _loadingState = {};
  final Map<int, String> _stateErrors = {};
  final Map<int, int> _stateGeneration = {};
  String? _knownSessionId;
  int _syncGeneration = 0;
  bool _disposed = false;

  bool isFavorite(int movieId) => _favorites.contains(movieId);

  double? ratingOf(int movieId) => _ratings[movieId];

  bool isBusy(int movieId) => _busy.contains(movieId);

  bool isLoadingState(int movieId) => _loadingState.contains(movieId);

  String? stateError(int movieId) => _stateErrors[movieId];

  Future<void> syncFavorites() async {
    final session = _auth.session;
    if (session == null) return;
    final generation = ++_syncGeneration;
    final busyBefore = Set<int>.of(_busy);
    final favoritesBefore = Set<int>.of(_favorites);
    try {
      final ids = await _repository.favoriteIds(session);
      if (_disposed || generation != _syncGeneration) return;
      if (_auth.session?.sessionId != session.sessionId) return;
      for (final id in busyBefore) {
        if (favoritesBefore.contains(id)) {
          ids.add(id);
        } else {
          ids.remove(id);
        }
      }
      _favorites
        ..clear()
        ..addAll(ids);
      _notify();
    } catch (_) {
      // O coração é corrigido ao abrir o filme.
    }
  }

  Future<void> loadAccountState(int movieId) async {
    final session = _auth.session;
    if (session == null) return;
    final generation = (_stateGeneration[movieId] ?? 0) + 1;
    _stateGeneration[movieId] = generation;
    _loadingState.add(movieId);
    _stateErrors.remove(movieId);
    _notify();

    try {
      final state = await _repository.accountState(
        session: session,
        movieId: movieId,
      );
      if (_disposed || _stateGeneration[movieId] != generation) return;
      if (state.favorite) {
        _favorites.add(movieId);
      } else if (!_busy.contains(movieId)) {
        _favorites.remove(movieId);
      }
      final rating = state.rating;
      if (rating == null) {
        _ratings.remove(movieId);
      } else {
        _ratings[movieId] = rating;
      }
    } catch (error) {
      if (_disposed || _stateGeneration[movieId] != generation) return;
      _stateErrors[movieId] = errorText(error);
    } finally {
      _loadingState.remove(movieId);
      if (!_disposed && _stateGeneration[movieId] == generation) _notify();
    }
  }

  Future<String> toggleFavorite(Movie movie) async {
    final session = _sessionOrThrow();
    if (_busy.contains(movie.id)) {
      throw const AppException('Aguarde a operação anterior deste filme.');
    }
    final favorite = !_favorites.contains(movie.id);
    _busy.add(movie.id);
    _stateGeneration[movie.id] = (_stateGeneration[movie.id] ?? 0) + 1;
    _notify();
    try {
      await _repository.setFavorite(
        session: session,
        movieId: movie.id,
        favorite: favorite,
      );
      if (favorite) {
        _favorites.add(movie.id);
      } else {
        _favorites.remove(movie.id);
      }
      return favorite
          ? '${movie.title} foi adicionado aos favoritos.'
          : '${movie.title} foi removido dos favoritos.';
    } finally {
      _busy.remove(movie.id);
      _notify();
    }
  }

  Future<String> rate(Movie movie, double value) async {
    final session = _sessionOrThrow();
    if (!isValidTmdbRating(value)) {
      throw const AppException(
        'A nota precisa estar entre 0,5 e 10, com intervalos de 0,5.',
      );
    }
    if (_busy.contains(movie.id)) {
      throw const AppException('Aguarde a operação anterior deste filme.');
    }
    _busy.add(movie.id);
    _stateGeneration[movie.id] = (_stateGeneration[movie.id] ?? 0) + 1;
    _notify();
    try {
      await _repository.rate(session: session, movieId: movie.id, value: value);
      _ratings[movie.id] = value;
      return 'Nota ${value.toStringAsFixed(1).replaceAll('.', ',')} registrada para ${movie.title}.';
    } finally {
      _busy.remove(movie.id);
      _notify();
    }
  }

  Future<String> deleteRating(Movie movie) async {
    final session = _sessionOrThrow();
    if (_busy.contains(movie.id)) {
      throw const AppException('Aguarde a operação anterior deste filme.');
    }
    _busy.add(movie.id);
    _stateGeneration[movie.id] = (_stateGeneration[movie.id] ?? 0) + 1;
    _notify();
    try {
      await _repository.deleteRating(session: session, movieId: movie.id);
      _ratings.remove(movie.id);
      return 'Avaliação de ${movie.title} removida.';
    } finally {
      _busy.remove(movie.id);
      _notify();
    }
  }

  AuthSession _sessionOrThrow() {
    final session = _auth.session;
    if (session == null) {
      throw const AppException('Entre na sua conta TMDB para continuar.');
    }
    return session;
  }

  void _handleAuth() {
    final sessionId = _auth.session?.sessionId;
    if (sessionId == _knownSessionId) return;
    _knownSessionId = sessionId;
    _syncGeneration++;
    if (sessionId == null) {
      _favorites.clear();
      _ratings.clear();
      _stateErrors.clear();
      _notify();
      return;
    }
    unawaited(syncFavorites());
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_handleAuth);
    super.dispose();
  }
}
