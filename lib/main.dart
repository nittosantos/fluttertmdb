import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tmdb_filmes/app.dart';
import 'package:tmdb_filmes/core/config/tmdb_config.dart';
import 'package:tmdb_filmes/core/network/dio_client.dart';
import 'package:tmdb_filmes/core/theme/app_theme.dart';
import 'package:tmdb_filmes/data/api/tmdb_api.dart';
import 'package:tmdb_filmes/data/local/session_store.dart';
import 'package:tmdb_filmes/data/repositories/tmdb_repository.dart';
import 'package:tmdb_filmes/presentation/screens/missing_key_screen.dart';
import 'package:tmdb_filmes/state/auth_controller.dart';
import 'package:tmdb_filmes/state/movie_actions_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!TmdbConfig.hasApiKey) {
    runApp(const MissingKeyApp());
    return;
  }

  final preferences = await SharedPreferences.getInstance();
  final repository = TmdbRepositoryImpl(
    TmdbApi(createTmdbDio(TmdbConfig.apiKey)),
  );
  final auth = AuthController(
    repository,
    SharedPreferencesSessionStore(preferences),
  );
  await auth.hydrate();
  final actions = MovieActionsController(repository, auth);
  if (auth.isAuthenticated) {
    await actions.syncFavorites();
  }

  runApp(TmdbApp(repository: repository, auth: auth, actions: actions));
}

class MissingKeyApp extends StatelessWidget {
  const MissingKeyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Filmes TMDB',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.cinema(),
      home: const MissingKeyScreen(),
    );
  }
}
