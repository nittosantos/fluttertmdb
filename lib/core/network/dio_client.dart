import 'package:dio/dio.dart';
import 'package:tmdb_filmes/core/config/tmdb_config.dart';

Dio createTmdbDio(String credential) {
  final bearer = TmdbConfig.isReadAccessToken(credential);
  return Dio(
    BaseOptions(
      baseUrl: TmdbConfig.baseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      sendTimeout: const Duration(seconds: 12),
      queryParameters: bearer
          ? const <String, dynamic>{}
          : {'api_key': credential},
      headers: {
        'Accept': 'application/json',
        'User-Agent': 'TmdbFilmes/1.0 (Flutter; PDM2)',
        if (bearer) 'Authorization': 'Bearer $credential',
      },
      responseType: ResponseType.json,
    ),
  );
}
