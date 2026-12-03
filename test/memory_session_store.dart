import 'package:tmdb_filmes/data/models/auth_session.dart';
import 'package:tmdb_filmes/data/local/session_store.dart';

class MemorySessionStore implements SessionStore {
  AuthSession? value;

  @override
  Future<void> clear() async {
    value = null;
  }

  @override
  Future<AuthSession?> read() async => value;

  @override
  Future<void> save(AuthSession session) async {
    value = session;
  }
}
