import 'package:dio/dio.dart';
import 'package:tmdb_filmes/data/models/account_details.dart';
import 'package:tmdb_filmes/data/models/movie_account_state.dart';
import 'package:tmdb_filmes/data/models/movie_page.dart';

class TmdbCallException implements Exception {
  const TmdbCallException(this.message);

  final String message;
}

class TmdbApi {
  TmdbApi(this._dio);

  final Dio _dio;

  Future<MoviePage> upcoming({required int page}) async {
    final response = await _dio.get<dynamic>(
      '/movie/upcoming',
      queryParameters: {'language': 'pt-BR', 'page': page},
    );
    return MoviePage.fromJson(_asMap(response.data));
  }

  Future<String> createRequestToken() async {
    final data = _asMap(
      (await _dio.get<dynamic>('/authentication/token/new')).data,
    );
    _ensureSuccess(data);
    final token = data['request_token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('Token de requisição ausente.');
    }
    return token;
  }

  Future<void> validateLogin({
    required String username,
    required String password,
    required String requestToken,
  }) async {
    final data = _asMap(
      (await _dio.post<dynamic>(
        '/authentication/token/validate_with_login',
        data: {
          'username': username,
          'password': password,
          'request_token': requestToken,
        },
      )).data,
    );
    _ensureSuccess(data);
  }

  Future<String> createSession(String requestToken) async {
    final data = _asMap(
      (await _dio.post<dynamic>(
        '/authentication/session/new',
        data: {'request_token': requestToken},
      )).data,
    );
    _ensureSuccess(data);
    final sessionId = data['session_id'];
    if (sessionId is! String || sessionId.isEmpty) {
      throw const FormatException('Sessão ausente.');
    }
    return sessionId;
  }

  Future<void> deleteSession(String sessionId) {
    return _dio.delete<dynamic>(
      '/authentication/session',
      data: {'session_id': sessionId},
    );
  }

  Future<AccountDetails> account(String sessionId) async {
    final response = await _dio.get<dynamic>(
      '/account',
      queryParameters: {'session_id': sessionId},
    );
    return AccountDetails.fromJson(_asMap(response.data));
  }

  Future<void> setFavorite({
    required int accountId,
    required String sessionId,
    required int movieId,
    required bool favorite,
  }) async {
    final data = _asMap(
      (await _dio.post<dynamic>(
        '/account/$accountId/favorite',
        queryParameters: {'session_id': sessionId},
        data: {
          'media_type': 'movie',
          'media_id': movieId,
          'favorite': favorite,
        },
      )).data,
    );
    _ensureSuccess(data);
  }

  Future<void> addRating({
    required int movieId,
    required String sessionId,
    required double value,
  }) async {
    final data = _asMap(
      (await _dio.post<dynamic>(
        '/movie/$movieId/rating',
        queryParameters: {'session_id': sessionId},
        data: {'value': value},
        options: Options(contentType: 'application/json;charset=utf-8'),
      )).data,
    );
    _ensureSuccess(data);
  }

  Future<void> deleteRating({
    required int movieId,
    required String sessionId,
  }) async {
    final data = _asMap(
      (await _dio.delete<dynamic>(
        '/movie/$movieId/rating',
        queryParameters: {'session_id': sessionId},
      )).data,
    );
    _ensureSuccess(data);
  }

  Future<MovieAccountState> accountState({
    required int movieId,
    required String sessionId,
  }) async {
    final response = await _dio.get<dynamic>(
      '/movie/$movieId/account_states',
      queryParameters: {'session_id': sessionId},
    );
    return MovieAccountState.fromJson(_asMap(response.data));
  }

  Future<Set<int>> favoriteIds({
    required int accountId,
    required String sessionId,
  }) async {
    final ids = <int>{};
    var page = 1;
    var totalPages = 1;
    while (page <= totalPages && page <= 5) {
      final data = _asMap(
        (await _dio.get<dynamic>(
          '/account/$accountId/favorite/movies',
          queryParameters: {
            'session_id': sessionId,
            'language': 'pt-BR',
            'page': page,
          },
        )).data,
      );
      final results = data['results'];
      if (results is List) {
        for (final item in results) {
          if (item is Map && item['id'] is int) ids.add(item['id'] as int);
        }
      }
      final reported = data['total_pages'];
      totalPages = reported is int ? reported : page;
      page++;
    }
    return ids;
  }
}

Map<String, dynamic> _asMap(Object? data) {
  if (data is Map<String, dynamic>) return data;
  if (data is Map) return Map<String, dynamic>.from(data);
  throw const FormatException('Resposta vazia.');
}

void _ensureSuccess(Map<String, dynamic> data) {
  if (data['success'] == false) {
    throw const TmdbCallException('A TMDB recusou a operação.');
  }
}
