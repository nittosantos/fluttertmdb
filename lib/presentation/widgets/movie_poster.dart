import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tmdb_filmes/data/models/movie.dart';

class MoviePoster extends StatelessWidget {
  const MoviePoster({required this.movie, this.size = 'w342', super.key});

  final Movie movie;
  final String size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final url = movie.posterUrl(size: size);
    if (url == null) return _PosterFallback(scheme: scheme);

    return SizedBox.expand(
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 180),
        placeholder: (context, _) =>
            _PosterFallback(scheme: scheme, loading: true),
        errorWidget: (context, _, _) => _PosterFallback(scheme: scheme),
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback({required this.scheme, this.loading = false});

  final ColorScheme scheme;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.primary,
                ),
              )
            : Icon(Icons.movie_outlined, color: scheme.onSurfaceVariant),
      ),
    );
  }
}
