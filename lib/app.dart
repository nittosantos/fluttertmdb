import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tmdb_filmes/core/theme/app_theme.dart';
import 'package:tmdb_filmes/data/repositories/tmdb_repository.dart';
import 'package:tmdb_filmes/presentation/screens/upcoming_screen.dart';
import 'package:tmdb_filmes/state/auth_controller.dart';
import 'package:tmdb_filmes/state/movie_actions_controller.dart';
import 'package:tmdb_filmes/state/upcoming_controller.dart';

class TmdbApp extends StatelessWidget {
  const TmdbApp({
    required this.repository,
    required this.auth,
    required this.actions,
    super.key,
  });

  final TmdbRepository repository;
  final AuthController auth;
  final MovieActionsController actions;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<MovieActionsController>.value(value: actions),
        ChangeNotifierProvider<UpcomingController>(
          create: (_) => UpcomingController(repository)..load(),
        ),
      ],
      child: MaterialApp(
        title: 'Filmes TMDB',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.cinema(),
        home: const UpcomingScreen(),
      ),
    );
  }
}
