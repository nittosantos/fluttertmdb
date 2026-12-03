const tmdbRatingMin = 0.5;
const tmdbRatingMax = 10.0;
const tmdbRatingStep = 0.5;

bool isValidTmdbRating(double value) {
  if (value < tmdbRatingMin || value > tmdbRatingMax) return false;
  final steps = value / tmdbRatingStep;
  return (steps - steps.round()).abs() < 0.001;
}
