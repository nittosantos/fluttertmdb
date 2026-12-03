import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tmdb_filmes/core/errors/app_exception.dart';
import 'package:tmdb_filmes/core/network/dio_client.dart';
import 'package:tmdb_filmes/data/api/tmdb_api.dart';
import 'package:tmdb_filmes/data/models/auth_session.dart';
import 'package:tmdb_filmes/data/repositories/tmdb_repository.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final ResponseBody Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return _handler(options);
  }
}

ResponseBody _json(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  const session = AuthSession(
    sessionId: 'sess',
    accountId: 99,
    username: 'ada',
  );

  test('upcoming envia a chave e converte título, pôster e data', () async {
    final dio = createTmdbDio('chave-teste');
    late RequestOptions captured;
    dio.httpClientAdapter = _StubAdapter((options) {
      captured = options;
      return _json({
        'page': 1,
        'total_pages': 3,
        'results': [
          {
            'id': 10,
            'title': 'Duna',
            'poster_path': '/duna.jpg',
            'release_date': '2026-12-18',
            'overview': 'Deserto.',
          },
        ],
      }, 200);
    });

    final page = await TmdbRepositoryImpl(TmdbApi(dio)).upcoming(page: 1);

    expect(captured.uri.path, endsWith('/movie/upcoming'));
    expect(captured.uri.queryParameters['api_key'], 'chave-teste');
    expect(captured.uri.queryParameters['language'], 'pt-BR');
    expect(captured.uri.queryParameters['page'], '1');
    expect(page.hasMore, isTrue);
    expect(page.movies.single.title, 'Duna');
    expect(page.movies.single.releaseDate, '2026-12-18');
    expect(page.movies.single.posterUrl(), contains('/w342/duna.jpg'));
  });

  test('token de leitura vai no cabeçalho e não na query', () async {
    final dio = createTmdbDio('eyJ.token.de.teste');
    late RequestOptions captured;
    dio.httpClientAdapter = _StubAdapter((options) {
      captured = options;
      return _json({'page': 1, 'total_pages': 1, 'results': []}, 200);
    });

    await TmdbRepositoryImpl(TmdbApi(dio)).upcoming(page: 1);

    expect(captured.uri.queryParameters.containsKey('api_key'), isFalse);
    expect(captured.headers['Authorization'], 'Bearer eyJ.token.de.teste');
  });

  test('login percorre token, senha, sessão e conta', () async {
    final dio = createTmdbDio('chave-teste');
    dio.httpClientAdapter = _StubAdapter((options) {
      final path = options.uri.path;
      if (path.endsWith('/authentication/token/new')) {
        return _json({'success': true, 'request_token': 'req'}, 200);
      }
      if (path.endsWith('/authentication/token/validate_with_login')) {
        final body = Map<String, dynamic>.from(options.data as Map);
        expect(body['username'], 'ada');
        expect(body['password'], 'secret');
        expect(body['request_token'], 'req');
        return _json({'success': true}, 200);
      }
      if (path.endsWith('/authentication/session/new')) {
        return _json({'success': true, 'session_id': 'sess'}, 200);
      }
      if (path.endsWith('/account')) {
        return _json({'id': 99, 'username': 'ada'}, 200);
      }
      return _json({'status_code': 34}, 404);
    });

    final result = await TmdbRepositoryImpl(TmdbApi(dio))
        .login(username: 'ada', password: 'secret');

    expect(result.sessionId, 'sess');
    expect(result.accountId, 99);
    expect(result.username, 'ada');
  });

  test('senha inválida vira mensagem em português', () async {
    final dio = createTmdbDio('chave-teste');
    dio.httpClientAdapter = _StubAdapter((options) {
      if (options.uri.path.endsWith('/authentication/token/new')) {
        return _json({'success': true, 'request_token': 'req'}, 200);
      }
      return _json({'status_code': 30, 'status_message': 'Invalid'}, 401);
    });

    expect(
      () =>
          TmdbRepositoryImpl(TmdbApi(dio))
              .login(username: 'ada', password: 'errada'),
      throwsA(
        isA<AppException>().having(
          (error) => error.message,
          'message',
          'Usuário ou senha da TMDB inválidos.',
        ),
      ),
    );
  });

  test('favorito, nota e exclusão usam os endpoints autenticados', () async {
    final dio = createTmdbDio('chave-teste');
    final calls = <RequestOptions>[];
    dio.httpClientAdapter = _StubAdapter((options) {
      calls.add(options);
      return _json({'success': true, 'status_code': 1}, 200);
    });
    final repository = TmdbRepositoryImpl(TmdbApi(dio));

    await repository.setFavorite(session: session, movieId: 10, favorite: true);
    await repository.rate(session: session, movieId: 10, value: 8.5);
    await repository.deleteRating(session: session, movieId: 10);

    expect(calls[0].method, 'POST');
    expect(calls[0].uri.path, endsWith('/account/99/favorite'));
    expect(calls[0].uri.queryParameters['session_id'], 'sess');
    expect(calls[0].data, {
      'media_type': 'movie',
      'media_id': 10,
      'favorite': true,
    });

    expect(calls[1].method, 'POST');
    expect(calls[1].uri.path, endsWith('/movie/10/rating'));
    expect(calls[1].data, {'value': 8.5});
    expect(calls[1].contentType, 'application/json;charset=utf-8');

    expect(calls[2].method, 'DELETE');
    expect(calls[2].uri.path, endsWith('/movie/10/rating'));
  });

  test('rejeita nota fora do intervalo de 0,5', () {
    final repository = TmdbRepositoryImpl(
      TmdbApi(createTmdbDio('chave-teste')),
    );

    expect(
      () => repository.rate(session: session, movieId: 10, value: 0.4),
      throwsA(isA<AppException>()),
    );
    expect(
      () => repository.rate(session: session, movieId: 10, value: 10.5),
      throwsA(isA<AppException>()),
    );
  });
}
