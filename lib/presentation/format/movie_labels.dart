String formatReleaseDate(String raw) {
  final value = raw.trim();
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(value);
  if (match == null) {
    return value.isEmpty ? 'Data não informada' : value;
  }
  return '${match[3]}/${match[2]}/${match[1]}';
}

String releaseLabel(String raw) {
  final formatted = formatReleaseDate(raw);
  if (formatted == 'Data não informada') return formatted;
  return 'Lançamento: $formatted';
}

String formatRating(double value) {
  return value.toStringAsFixed(1).replaceAll('.', ',');
}
