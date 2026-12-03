import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tmdb_filmes/data/local/session_store.dart';
import 'package:tmdb_filmes/data/models/auth_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('grava e lê a sessão sem a senha', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final store = SharedPreferencesSessionStore(preferences);
    const session = AuthSession(
      sessionId: 'sess',
      accountId: 4,
      username: 'ada',
    );

    await store.save(session);
    final raw = preferences.getString('tmdb_session');
    expect(raw, isNotNull);
    expect(raw!.contains('password'), isFalse);

    final restored = await store.read();
    expect(restored?.sessionId, 'sess');
    expect(restored?.accountId, 4);

    await store.clear();
    expect(await store.read(), isNull);
  });
}
