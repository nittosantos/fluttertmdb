import 'package:dio/dio.dart';
import 'package:tmdb_filmes/core/domain/tmdb_rating.dart';
import 'package:tmdb_filmes/core/errors/app_exception.dart';
import 'package:tmdb_filmes/core/network/dio_errors.dart';
import 'package:tmdb_filmes/data/api/tmdb_api.dart';
import 'package:tmdb_filmes/data/models/auth_session.dart';
import 'package:tmdb_filmes/data/models/movie_account_state.dart';
import 'package:tmdb_filmes/data/models/movie_page.dart';

abstract class TmdbRepository {
  Future<MoviePage> upcoming({required int page});

  Future<AuthSession> login({
    required String username,
    required String password,
  });

  Future<void> logout(String sessionId);

  Future<void> ensureSession(AuthSession session);

  Future<void> setFavorite({
    required AuthSession session,
    required int movieId,
    required bool favorite,
  });

  Future<void> rate({
    required AuthSession session,
    required int movieId,
    required double value,
  });

  Future<void> deleteRating({
    required AuthSession session,
    required int movieId,
  });

  Future<MovieAccountState> accountState({
    required AuthSession session,
    required int movieId,
  });

  Future<Set<int>> favoriteIds(AuthSession session);
}

class TmdbRepositoryImpl implements TmdbRepository {
  TmdbRepositoryImpl(this._api);

  final TmdbApi _api;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      throw AppException(messageFromDio(error));
    } on TmdbCallException catch (error) {
      throw AppException(error.message);
    } on FormatException {
      throw const AppException(
        'A resposta da TMDB veio em um formato inesperado.',
      );
    } on TypeError {
      throw const AppException(
        'A resposta da TMDB veio em um formato inesperado.',
      );
    }
  }

  @override
  Future<MoviePage> upcoming({required int page}) {
    return _guard(() => _api.upcoming(page: page));
  }

  @override
  Future<AuthSession> login({
    required String username,
    required String password,
  }) {
    return _guard(() async {
      final token = await _api.createRequestToken();
      await _api.validateLogin(
        username: username,
        password: password,
        requestToken: token,
      );
      final sessionId = await _api.createSession(token);
      final account = await _api.account(sessionId);
      return AuthSession(
        sessionId: sessionId,
        accountId: account.id,
        username: account.username,
      );
    });
  }

  @override
  Future<void> logout(String sessionId) async {
    try {
      await _api.deleteSession(sessionId);
    } on DioException {
      // A sessão local é apagada mesmo se a TMDB não responder.
    }
  }

  @override
  Future<void> ensureSession(AuthSession session) async {
    try {
      await _api.account(session.sessionId);
    } on DioException catch (error) {
      final code = error.response?.statusCode;
      if (code == 401 || code == 403) {
        throw const SessionExpiredException();
      }
    }
  }

  @override
  Future<void> setFavorite({
    required AuthSession session,
    required int movieId,
    required bool favorite,
  }) {
    return _guard(
      () => _api.setFavorite(
        accountId: session.accountId,
        sessionId: session.sessionId,
        movieId: movieId,
        favorite: favorite,
      ),
    );
  }

  @override
  Future<void> rate({
    required AuthSession session,
    required int movieId,
    required double value,
  }) {
    if (!isValidTmdbRating(value)) {
      throw const AppException(
        'A nota precisa estar entre 0,5 e 10, com intervalos de 0,5.',
      );
    }
    return _guard(
      () => _api.addRating(
        movieId: movieId,
        sessionId: session.sessionId,
        value: value,
      ),
    );
  }

  @override
  Future<void> deleteRating({
    required AuthSession session,
    required int movieId,
  }) {
    return _guard(
      () => _api.deleteRating(movieId: movieId, sessionId: session.sessionId),
    );
  }

  @override
  Future<MovieAccountState> accountState({
    required AuthSession session,
    required int movieId,
  }) {
    return _guard(
      () => _api.accountState(movieId: movieId, sessionId: session.sessionId),
    );
  }

  @override
  Future<Set<int>> favoriteIds(AuthSession session) {
    return _guard(
      () => _api.favoriteIds(
        accountId: session.accountId,
        sessionId: session.sessionId,
      ),
    );
  }
}
