import 'package:flutter/foundation.dart';
import 'package:tmdb_filmes/core/errors/app_exception.dart';
import 'package:tmdb_filmes/data/local/session_store.dart';
import 'package:tmdb_filmes/data/models/auth_session.dart';
import 'package:tmdb_filmes/data/repositories/tmdb_repository.dart';

enum AuthStatus { unauthenticated, authenticating, authenticated }

class AuthController extends ChangeNotifier {
  AuthController(this._repository, this._store);

  final TmdbRepository _repository;
  final SessionStore _store;

  AuthStatus _status = AuthStatus.unauthenticated;
  AuthSession? _session;
  String? _errorMessage;
  bool _disposed = false;

  AuthStatus get status => _status;
  AuthSession? get session => _session;
  bool get isAuthenticated => _session != null;
  bool get isAuthenticating => _status == AuthStatus.authenticating;

  String? takeError() {
    final message = _errorMessage;
    _errorMessage = null;
    return message;
  }

  Future<void> hydrate() async {
    final stored = await _store.read();
    if (stored == null) {
      _status = AuthStatus.unauthenticated;
      _notify();
      return;
    }

    try {
      await _repository.ensureSession(stored);
      _session = stored;
      _status = AuthStatus.authenticated;
    } on SessionExpiredException catch (error) {
      await _store.clear();
      _session = null;
      _status = AuthStatus.unauthenticated;
      _errorMessage = error.message;
    } catch (_) {
      _session = stored;
      _status = AuthStatus.authenticated;
    }
    _notify();
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final user = username.trim();
    if (user.isEmpty || password.isEmpty) {
      throw const AppException('Informe usuário e senha da TMDB.');
    }

    _status = AuthStatus.authenticating;
    _errorMessage = null;
    _notify();

    try {
      final session = await _repository.login(
        username: user,
        password: password,
      );
      await _store.save(session);
      _session = session;
      _status = AuthStatus.authenticated;
      _notify();
    } catch (error) {
      _status = _session == null
          ? AuthStatus.unauthenticated
          : AuthStatus.authenticated;
      final message = errorText(error);
      _errorMessage = message;
      _notify();
      throw AppException(message);
    }
  }

  Future<void> logout() async {
    final current = _session;
    _session = null;
    _status = AuthStatus.unauthenticated;
    _notify();
    await _store.clear();
    if (current != null) {
      await _repository.logout(current.sessionId);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
