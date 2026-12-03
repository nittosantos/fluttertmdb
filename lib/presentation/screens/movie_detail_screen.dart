import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tmdb_filmes/core/domain/tmdb_rating.dart';
import 'package:tmdb_filmes/core/errors/app_exception.dart';
import 'package:tmdb_filmes/core/theme/app_theme.dart';
import 'package:tmdb_filmes/data/models/movie.dart';
import 'package:tmdb_filmes/presentation/format/movie_labels.dart';
import 'package:tmdb_filmes/presentation/screens/login_screen.dart';
import 'package:tmdb_filmes/presentation/widgets/movie_poster.dart';
import 'package:tmdb_filmes/state/auth_controller.dart';
import 'package:tmdb_filmes/state/movie_actions_controller.dart';

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({required this.movie, super.key});

  final Movie movie;

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  late final AuthController _auth = context.read<AuthController>();

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onAuth);
    _loadState();
  }

  void _onAuth() {
    if (_auth.isAuthenticated) _loadState();
  }

  void _loadState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_auth.isAuthenticated) return;
      context.read<MovieActionsController>().loadAccountState(widget.movie.id);
    });
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuth);
    super.dispose();
  }

  Future<void> _run(Future<String> action) async {
    try {
      final message = await action;
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final theme = Theme.of(context);
    final actions = context.watch<MovieActionsController>();
    final auth = context.watch<AuthController>();
    final favorite = actions.isFavorite(movie.id);
    final busy = actions.isBusy(movie.id);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const SizedBox.shrink(),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: 460,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MoviePoster(movie: movie, size: 'w500'),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xCC07111F),
                            Color(0x0007111F),
                            Color(0xFF07111F),
                          ],
                          stops: [0, 0.38, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 8,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            movie.title,
                            style: theme.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 8),
                          _DateChip(label: releaseLabel(movie.releaseDate)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (movie.overview.trim().isNotEmpty) ...[
                      Text('Sinopse', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(
                        movie.overview,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          height: 1.45,
                          color: const Color(0xFFD5E2F0),
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],
                    if (!auth.isAuthenticated)
                      _LoginPrompt(onLogin: () => LoginScreen.open(context))
                    else ...[
                      FilledButton.icon(
                        onPressed: busy
                            ? null
                            : () => _run(actions.toggleFavorite(movie)),
                        icon: busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF04241A),
                                ),
                              )
                            : Icon(
                                favorite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: favorite
                                    ? AppTheme.favorite
                                    : const Color(0xFF04241A),
                              ),
                        label: Text(
                          favorite
                              ? 'Remover dos favoritos'
                              : 'Adicionar aos favoritos',
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text('Sua avaliação', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 10),
                      if (actions.isLoadingState(movie.id))
                        const LinearProgressIndicator()
                      else if (actions.stateError(movie.id) != null)
                        _StateErrorRetry(
                          message: actions.stateError(movie.id)!,
                          onRetry: () => actions.loadAccountState(movie.id),
                        )
                      else
                        _RatingEditor(
                          saved: actions.ratingOf(movie.id),
                          busy: busy,
                          onSave: (value) => _run(actions.rate(movie, value)),
                          onDelete: actions.ratingOf(movie.id) == null
                              ? null
                              : () => _run(actions.deleteRating(movie)),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xCC14233A),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF314864)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today_outlined, size: 14),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Entre para favoritar e avaliar este filme.'),
            const SizedBox(height: 12),
            FilledButton(onPressed: onLogin, child: const Text('Entrar')),
          ],
        ),
      ),
    );
  }
}

class _StateErrorRetry extends StatelessWidget {
  const _StateErrorRetry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        TextButton(onPressed: onRetry, child: const Text('Tentar de novo')),
      ],
    );
  }
}

class _RatingEditor extends StatefulWidget {
  const _RatingEditor({
    required this.saved,
    required this.busy,
    required this.onSave,
    required this.onDelete,
  });

  final double? saved;
  final bool busy;
  final Future<void> Function(double value) onSave;
  final Future<void> Function()? onDelete;

  @override
  State<_RatingEditor> createState() => _RatingEditorState();
}

class _RatingEditorState extends State<_RatingEditor> {
  late double _value = widget.saved ?? 7;

  @override
  void didUpdateWidget(covariant _RatingEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.saved != oldWidget.saved && widget.saved != null) {
      _value = widget.saved!;
    }
    if (oldWidget.saved != null && widget.saved == null) {
      _value = 7;
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.saved;
    final changed = saved == null || (saved - _value).abs() > 0.01;
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatRating(_value),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.accent,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    saved == null
                        ? 'Escolha de 0,5 a 10, de meio em meio.'
                        : 'Nota salva: ${formatRating(saved)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFFD5E2F0),
                    ),
                  ),
                ),
              ],
            ),
            Slider(
              min: tmdbRatingMin,
              max: tmdbRatingMax,
              divisions: 19,
              value: _value,
              label: formatRating(_value),
              onChanged: widget.busy
                  ? null
                  : (value) => setState(() => _value = value),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: widget.busy || !changed
                    ? null
                    : () => widget.onSave(_value),
                child: const Text('Salvar nota'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: widget.busy || widget.onDelete == null
                    ? null
                    : () => widget.onDelete!(),
                child: const Text('Remover avaliação'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
