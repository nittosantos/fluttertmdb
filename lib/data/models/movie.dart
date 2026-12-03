import 'package:tmdb_filmes/core/config/tmdb_config.dart';

class Movie {
  const Movie({
    required this.id,
    required this.title,
    required this.posterPath,
    required this.releaseDate,
    required this.overview,
  });

  final int id;
  final String title;
  final String? posterPath;
  final String releaseDate;
  final String overview;

  String? posterUrl({String size = 'w342'}) {
    final path = posterPath;
    if (path == null || path.isEmpty) return null;
    final normalized = path.startsWith('/') ? path : '/$path';
    return '${TmdbConfig.imageBaseUrl}/$size$normalized';
  }

  factory Movie.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! int) {
      throw const FormatException('Filme sem id.');
    }
    final title = json['title'];
    return Movie(
      id: id,
      title: title is String && title.trim().isNotEmpty
          ? title.trim()
          : 'Sem título',
      posterPath: json['poster_path'] as String?,
      releaseDate: json['release_date'] as String? ?? '',
      overview: json['overview'] as String? ?? '',
    );
  }
}
