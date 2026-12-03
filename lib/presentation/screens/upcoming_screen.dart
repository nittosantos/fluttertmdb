import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tmdb_filmes/core/errors/app_exception.dart';
import 'package:tmdb_filmes/core/theme/app_theme.dart';
import 'package:tmdb_filmes/data/models/movie.dart';
import 'package:tmdb_filmes/presentation/screens/login_screen.dart';
import 'package:tmdb_filmes/presentation/screens/movie_detail_screen.dart';
import 'package:tmdb_filmes/presentation/widgets/movie_card.dart';
import 'package:tmdb_filmes/presentation/widgets/state_message.dart';
import 'package:tmdb_filmes/state/auth_controller.dart';
import 'package:tmdb_filmes/state/load_status.dart';
import 'package:tmdb_filmes/state/movie_actions_controller.dart';
import 'package:tmdb_filmes/state/upcoming_controller.dart';

class UpcomingScreen extends StatefulWidget {
  const UpcomingScreen({super.key});

  @override
  State<UpcomingScreen> createState() => _UpcomingScreenState();
}

class _UpcomingScreenState extends State<UpcomingScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final message = context.read<AuthController>().takeError();
      if (message == null) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 280) {
      context.read<UpcomingController>().loadMore();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _favorite(Movie movie) async {
    final auth = context.read<AuthController>();
    if (!auth.isAuthenticated) {
      await LoginScreen.open(context);
      if (!mounted || !context.read<AuthController>().isAuthenticated) return;
    }
    final actions = context.read<MovieActionsController>();
    try {
      final message = await actions.toggleFavorite(movie);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error))));
    }
  }

  Future<void> _logout() async {
    await context.read<AuthController>().logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Sessão encerrada.')));
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<UpcomingController>();
    final auth = context.watch<AuthController>();
    final actions = context.watch<MovieActionsController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Próximos lançamentos'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: auth.isAuthenticated
                  ? _AccountChip(
                      username: auth.session!.username,
                      onLogout: _logout,
                    )
                  : FilledButton(
                      onPressed: () => LoginScreen.open(context),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(84, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: const Text('Entrar'),
                    ),
            ),
          ),
        ],
      ),
      body: switch (catalog.status) {
        LoadStatus.loading => const LoadingView(
          message: 'Buscando os próximos lançamentos...',
        ),
        LoadStatus.error => StateMessage(
          icon: Icons.cloud_off_outlined,
          title: 'Não foi possível carregar',
          subtitle: catalog.errorMessage,
          actionLabel: 'Tentar de novo',
          onAction: catalog.load,
        ),
        LoadStatus.empty => StateMessage(
          icon: Icons.movie_outlined,
          title: 'Nenhum lançamento',
          subtitle: 'Não há filmes na lista de próximos lançamentos agora.',
          actionLabel: 'Atualizar',
          onAction: catalog.load,
        ),
        LoadStatus.success => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: RefreshIndicator(
              onRefresh: catalog.load,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width >= 840
                      ? 4
                      : width >= 600
                      ? 3
                      : 2;
                  return CustomScrollView(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: Text(
                            'Título, pôster e data dos filmes que estreiam em breve.',
                            style: TextStyle(color: Color(0xFF9BB0C9)),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.54,
                              ),
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final movie = catalog.movies[index];
                            return MovieCard(
                              key: ValueKey(movie.id),
                              movie: movie,
                              favorite: actions.isFavorite(movie.id),
                              busy: actions.isBusy(movie.id),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        MovieDetailScreen(movie: movie),
                                  ),
                                );
                              },
                              onFavorite: actions.isBusy(movie.id)
                                  ? null
                                  : () => _favorite(movie),
                            );
                          }, childCount: catalog.movies.length),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _ListFooter(controller: catalog),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      },
    );
  }
}

class _AccountChip extends StatelessWidget {
  const _AccountChip({required this.username, required this.onLogout});

  final String username;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final initial = username.isEmpty ? '?' : username[0].toUpperCase();
    return Tooltip(
      message: username,
      child: Material(
        color: const Color(0xFF17304C),
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onLogout,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: AppTheme.accent,
                  foregroundColor: const Color(0xFF04241A),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Sair',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.controller});

  final UpcomingController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final error = controller.loadMoreError;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Text(error, textAlign: TextAlign.center),
            TextButton(
              onPressed: controller.loadMore,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      );
    }
    return const SizedBox(height: 12);
  }
}
