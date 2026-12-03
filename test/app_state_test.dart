import 'package:flutter_test/flutter_test.dart';
import 'package:tmdb_filmes/core/domain/tmdb_rating.dart';
import 'package:tmdb_filmes/core/errors/app_exception.dart';
import 'package:tmdb_filmes/data/models/auth_session.dart';
import 'package:tmdb_filmes/data/models/movie.dart';
import 'package:tmdb_filmes/data/models/movie_account_state.dart';
import 'package:tmdb_filmes/data/models/movie_page.dart';
import 'package:tmdb_filmes/data/repositories/tmdb_repository.dart';
import 'package:tmdb_filmes/presentation/format/movie_labels.dart';
import 'package:tmdb_filmes/state/auth_controller.dart';
import 'package:tmdb_filmes/state/load_status.dart';
import 'package:tmdb_filmes/state/movie_actions_controller.dart';
import 'package:tmdb_filmes/state/upcoming_controller.dart';

import 'memory_session_store.dart';

void main() {
  test('formata a data e aceita só notas de meio em meio', () {
    expect(formatReleaseDate('2026-12-04'), '04/12/2026');
    expect(formatReleaseDate(''), 'Data não informada');
    expect(releaseLabel('2026-12-04'), 'Lançamento: 04/12/2026');
    expect(isValidTmdbRating(0.5), isTrue);
    expect(isValidTmdbRating(10), isTrue);
    expect(isValidTmdbRating(7.5), isTrue);
    expect(isValidTmdbRating(0), isFalse);
    expect(isValidTmdbRating(7.3), isFalse);
  });

  test('lê favorito e nota da conta', () {
    expect(
      MovieAccountState.fromJson({
        'favorite': true,
        'rated': {'value': 8.5},
      }).rating,
      8.5,
    );
    expect(
      MovieAccountState.fromJson({'favorite': false, 'rated': false}).rating,
      isNull,
    );
    expect(
      MoviePage.fromJson({
        'page': 2,
        'total_pages': 2,
        'results': [
          {'id': 1, 'title': 'A'},
        ],
      }).hasMore,
      isFalse,
    );
  });

  test('lista vazia e erro de rede', () async {
    final empty = UpcomingController(_Repo(page: _page(const [])));
    await empty.load();
    expect(empty.status, LoadStatus.empty);

    final broken = UpcomingController(_Repo(error: Exception('rede')));
    await broken.load();
    expect(broken.status, LoadStatus.error);
    expect(broken.errorMessage, 'Não foi possível concluir a operação.');
  });

  test('favoritar atualiza o estado e a falha não marca o filme', () async {
    final store = MemorySessionStore();
    final repo = _Repo();
    final auth = AuthController(repo, store);
    await store.save(_session);
    await auth.hydrate();
    final actions = MovieActionsController(repo, auth);
    final movie = Movie(
      id: 10,
      title: 'Duna',
      posterPath: null,
      releaseDate: '2026-12-18',
      overview: '',
    );

    final message = await actions.toggleFavorite(movie);
    expect(message, contains('adicionado'));
    expect(actions.isFavorite(10), isTrue);
    expect(repo.favorites.single, isTrue);

    repo.failFavorite = true;
    await expectLater(
      actions.toggleFavorite(movie),
      throwsA(isA<AppException>()),
    );
    expect(actions.isFavorite(10), isTrue);

    await actions.rate(movie, 9);
    expect(actions.ratingOf(10), 9);
    await actions.deleteRating(movie);
    expect(actions.ratingOf(10), isNull);

    auth.dispose();
    actions.dispose();
  });

  test('sessão expirada é esquecida na abertura', () async {
    final store = MemorySessionStore();
    await store.save(_session);
    final auth = AuthController(_Repo(expired: true), store);

    await auth.hydrate();

    expect(auth.isAuthenticated, isFalse);
    expect(auth.takeError(), contains('expirou'));
    expect(await store.read(), isNull);
    auth.dispose();
  });
}

const _session = AuthSession(sessionId: 'sess', accountId: 4, username: 'ada');

MoviePage _page(List<Movie> movies) {
  return MoviePage(page: 1, totalPages: 1, movies: movies);
}

class _Repo implements TmdbRepository {
  _Repo({this.page, this.error, this.expired = false});

  MoviePage? page;
  Object? error;
  bool expired;
  bool failFavorite = false;
  final favorites = <bool>[];
  final ratings = <double>[];
  var deleted = false;

  @override
  Future<MoviePage> upcoming({required int page}) async {
    final failure = error;
    if (failure != null) throw failure;
    return this.page ?? _page(const []);
  }

  @override
  Future<void> ensureSession(AuthSession session) async {
    if (expired) throw const SessionExpiredException();
  }

  @override
  Future<void> setFavorite({
    required AuthSession session,
    required int movieId,
    required bool favorite,
  }) async {
    if (failFavorite) throw const AppException('falhou');
    favorites.add(favorite);
  }

  @override
  Future<void> rate({
    required AuthSession session,
    required int movieId,
    required double value,
  }) async {
    ratings.add(value);
  }

  @override
  Future<void> deleteRating({
    required AuthSession session,
    required int movieId,
  }) async {
    deleted = true;
  }

  @override
  Future<AuthSession> login({
    required String username,
    required String password,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout(String sessionId) async {}

  @override
  Future<MovieAccountState> accountState({
    required AuthSession session,
    required int movieId,
  }) async {
    return const MovieAccountState(favorite: false, rating: null);
  }

  @override
  Future<Set<int>> favoriteIds(AuthSession session) async => {};
}
