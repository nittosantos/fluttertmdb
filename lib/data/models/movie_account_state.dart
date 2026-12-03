class MovieAccountState {
  const MovieAccountState({required this.favorite, required this.rating});

  final bool favorite;
  final double? rating;

  factory MovieAccountState.fromJson(Map<String, dynamic> json) {
    final rated = json['rated'];
    double? rating;
    if (rated is Map) {
      final value = rated['value'];
      if (value is num) rating = value.toDouble();
    }
    return MovieAccountState(
      favorite: json['favorite'] == true,
      rating: rating,
    );
  }
}
