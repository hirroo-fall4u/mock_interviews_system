/// Helpers for parsing, normalizing, and averaging interview scores on a 0.0–10.0 scale.
abstract final class ScoreUtils {
  static const double minScore = 0.0;
  static const double maxScore = 10.0;

  /// Clamps [score] to `0.0–10.0` and rounds to 1 decimal place.
  /// Returns `0.0` if [score] is `NaN` or infinite.
  static double normalizeScore(double score) {
    if (!score.isFinite) return 0.0;
    return double.parse(score.clamp(minScore, maxScore).toStringAsFixed(1));
  }

  /// Parses an AI-returned score value onto a consistent `0.0–10.0` scale.
  ///
  /// Accepts numbers, numeric strings, ratios like `"8/10"` or `"4 out of 5"`,
  /// percentages like `"75%"`, and normalizes `0–100` values if a model
  /// accidentally ignores the `0–10` instruction.
  static double? parseScoreToTenScale(dynamic rawScore) {
    double? parsed;
    if (rawScore is num && rawScore.isFinite) {
      parsed = rawScore.toDouble();
    } else if (rawScore is String) {
      final cleaned = rawScore.trim();
      final ratioMatch = RegExp(
        r'^(-?\d+(?:\.\d+)?)\s*(?:/|out\s+of)\s*(\d+(?:\.\d+)?)$',
        caseSensitive: false,
      ).firstMatch(cleaned);
      if (ratioMatch != null) {
        final numerator = double.tryParse(ratioMatch.group(1)!);
        final denominator = double.tryParse(ratioMatch.group(2)!);
        if (numerator != null && denominator != null && denominator > 0) {
          parsed = (numerator / denominator) * maxScore;
        }
      } else if (cleaned.endsWith('%')) {
        final percent =
            double.tryParse(cleaned.substring(0, cleaned.length - 1).trim());
        if (percent != null) {
          parsed = percent / 10.0;
        }
      } else {
        parsed = double.tryParse(cleaned);
      }
    }

    if (parsed == null || !parsed.isFinite) return null;

    // Normalize 0–100 scale values only when clearly above 10.
    if (parsed > maxScore && parsed <= 100.0) {
      parsed = parsed / 10.0;
    }

    return normalizeScore(parsed);
  }

  /// Computes the exact floating-point mean of valid finite [scores] on a
  /// `0.0–10.0` scale, rounded to 1 decimal place.
  ///
  /// Safely returns `0.0` when [scores] is empty or contains no finite values.
  static double computeAverageScore(Iterable<double> scores) {
    double sum = 0.0;
    int count = 0;
    for (final value in scores) {
      if (!value.isFinite) continue;
      sum += value.clamp(minScore, maxScore);
      count++;
    }
    if (count == 0) return 0.0;
    return normalizeScore(sum / count);
  }
}
