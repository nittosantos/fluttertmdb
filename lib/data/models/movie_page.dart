import 'package:tmdb_filmes/data/models/movie.dart';

class MoviePage {
  const MoviePage({
    required this.page,
    required this.totalPages,
    required this.movies,
  });

  final int page;
  final int totalPages;
  final List<Movie> movies;

  bool get hasMore => page < totalPages;

  factory MoviePage.fromJson(Map<String, dynamic> json) {
    final page = json['page'];
    final totalPages = json['total_pages'];
    final results = json['results'];
    if (page is! int || totalPages is! int || results is! List) {
      throw const FormatException('Lista de filmes em formato inesperado.');
    }
    return MoviePage(
      page: page,
      totalPages: totalPages,
      movies: [
        for (final item in results)
          if (item is Map) Movie.fromJson(Map<String, dynamic>.from(item)),
      ],
    );
  }
}
