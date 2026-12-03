import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tmdb_filmes/data/models/auth_session.dart';

abstract class SessionStore {
  Future<AuthSession?> read();

  Future<void> save(AuthSession session);

  Future<void> clear();
}

class SharedPreferencesSessionStore implements SessionStore {
  SharedPreferencesSessionStore(this._preferences);

  final SharedPreferences _preferences;

  static const _key = 'tmdb_session';

  @override
  Future<AuthSession?> read() async {
    final raw = _preferences.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return AuthSession.fromJson(Map<String, dynamic>.from(decoded));
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> save(AuthSession session) {
    return _preferences.setString(_key, jsonEncode(session.toJson()));
  }

  @override
  Future<void> clear() {
    return _preferences.remove(_key);
  }
}
