import 'package:flutter/foundation.dart';
import 'package:tmdb_filmes/core/errors/app_exception.dart';
import 'package:tmdb_filmes/data/models/movie.dart';
import 'package:tmdb_filmes/data/repositories/tmdb_repository.dart';
import 'package:tmdb_filmes/state/load_status.dart';

class UpcomingController extends ChangeNotifier {
  UpcomingController(this._repository);

  final TmdbRepository _repository;

  LoadStatus _status = LoadStatus.loading;
  List<Movie> _movies = const [];
  String? _errorMessage;
  bool _isLoadingMore = false;
  String? _loadMoreError;
  bool _hasMore = false;
  int _nextPage = 1;
  int _generation = 0;
  bool _disposed = false;

  LoadStatus get status => _status;
  List<Movie> get movies => _movies;
  String? get errorMessage => _errorMessage;
  bool get isLoadingMore => _isLoadingMore;
  String? get loadMoreError => _loadMoreError;
  bool get hasMore => _hasMore;

  Future<void> load() async {
    final generation = ++_generation;
    _status = LoadStatus.loading;
    _errorMessage = null;
    _loadMoreError = null;
    _isLoadingMore = false;
    _movies = const [];
    _hasMore = false;
    _nextPage = 1;
    _notify();

    try {
      final page = await _repository.upcoming(page: 1);
      if (generation != _generation || _disposed) return;
      _movies = page.movies;
      _nextPage = page.page + 1;
      _hasMore = page.hasMore;
      _status = _movies.isEmpty ? LoadStatus.empty : LoadStatus.success;
    } catch (error) {
      if (generation != _generation || _disposed) return;
      _status = LoadStatus.error;
      _errorMessage = errorText(error);
    }
    _notify();
  }

  Future<void> loadMore() async {
    if (_status != LoadStatus.success || _isLoadingMore || !_hasMore) return;
    final generation = _generation;
    _isLoadingMore = true;
    _loadMoreError = null;
    _notify();

    try {
      final page = await _repository.upcoming(page: _nextPage);
      if (generation != _generation || _disposed) return;
      _movies = [..._movies, ...page.movies];
      _nextPage = page.page + 1;
      _hasMore = page.hasMore;
    } catch (error) {
      if (generation != _generation || _disposed) return;
      _loadMoreError = errorText(error);
    }
    _isLoadingMore = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
