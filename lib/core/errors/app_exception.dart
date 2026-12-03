class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SessionExpiredException extends AppException {
  const SessionExpiredException() : super('Sua sessão expirou. Entre de novo.');
}

String errorText(Object error) {
  if (error is AppException) return error.message;
  return 'Não foi possível concluir a operação.';
}
