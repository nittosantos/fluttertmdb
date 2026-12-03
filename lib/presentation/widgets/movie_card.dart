import 'package:material_ui/material_ui.dart';
import 'package:tmdb_filmes/core/theme/app_theme.dart';
import 'package:tmdb_filmes/data/models/movie.dart';
import 'package:tmdb_filmes/presentation/format/movie_labels.dart';
import 'package:tmdb_filmes/presentation/widgets/movie_poster.dart';

class MovieCard extends StatelessWidget {
  const MovieCard({
    required this.movie,
    required this.favorite,
    required this.busy,
    required this.onTap,
    required this.onFavorite,
    super.key,
  });

  final Movie movie;
  final bool favorite;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback? onFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: MoviePoster(movie: movie)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 6, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 12,
                        color: Color(0xFF9BB0C9),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          formatReleaseDate(movie.releaseDate),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF9BB0C9),
                          ),
                        ),
                      ),
                      _FavoriteBadge(
                        favorite: favorite,
                        busy: busy,
                        onPressed: onFavorite,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteBadge extends StatelessWidget {
  const _FavoriteBadge({
    required this.favorite,
    required this.busy,
    required this.onPressed,
  });

  final bool favorite;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton(
        tooltip: favorite ? 'Remover dos favoritos' : 'Adicionar aos favoritos',
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                favorite ? Icons.favorite : Icons.favorite_border,
                size: 18,
                color: favorite ? AppTheme.favorite : const Color(0xFF9BB0C9),
              ),
      ),
    );
  }
}
