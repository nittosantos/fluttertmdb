import 'package:dio/dio.dart';

String messageFromDio(DioException error) {
  final tmdb = _tmdbMessage(error);
  if (tmdb != null) return tmdb;

  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return 'A conexão demorou demais. Verifique sua internet e tente de novo.';
    case DioExceptionType.connectionError:
      return 'Sem conexão com a internet.';
    case DioExceptionType.badResponse:
      final code = error.response?.statusCode;
      if (code == 401 || code == 403) {
        return 'Não foi possível autenticar. Entre de novo.';
      }
      if (code == 404) return 'Não encontramos esse filme.';
      if (code != null && code >= 500) {
        return 'A TMDB está indisponível agora. Tente de novo em instantes.';
      }
      return 'A TMDB retornou um erro${code == null ? '' : ' ($code)'}.';
    case DioExceptionType.cancel:
      return 'A consulta foi cancelada.';
    case DioExceptionType.badCertificate:
      return 'Não foi possível validar a conexão segura.';
    case DioExceptionType.unknown:
      return 'Falha inesperada ao falar com a TMDB.';
  }
}

String? _tmdbMessage(DioException error) {
  final data = error.response?.data;
  if (data is! Map) return null;
  switch (data['status_code']) {
    case 7:
      return 'Chave da API TMDB inválida. Confira o secrets.json.';
    case 30:
      return 'Usuário ou senha da TMDB inválidos.';
    case 3:
    case 17:
    case 33:
      return 'Não foi possível autenticar. Entre de novo.';
    case 34:
      return 'Não encontramos esse filme.';
    case 18:
      return 'A nota precisa estar entre 0,5 e 10, com intervalos de 0,5.';
    default:
      return null;
  }
}
