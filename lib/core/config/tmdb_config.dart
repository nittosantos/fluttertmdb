class TmdbConfig {
  const TmdbConfig._();

  static const apiKey = String.fromEnvironment('TMDB_API_KEY');
  static const baseUrl = 'https://api.themoviedb.org/3';
  static const imageBaseUrl = 'https://image.tmdb.org/t/p';

  static bool get hasApiKey => apiKey.isNotEmpty;

  static bool isReadAccessToken(String credential) =>
      credential.startsWith('eyJ');
}
