import '../data/models/enums.dart';

/// MET estimate: kcal ≈ MET × weightKg × hours.
///
/// Returns null when weight or duration is missing so the UI can leave the
/// value empty instead of inventing a number.
class CalorieEstimator {
  const CalorieEstimator();

  double? estimateKcal({
    required double? met,
    required ExerciseCategory category,
    required double? weightKg,
    required int durationSec,
  }) {
    if (weightKg == null || weightKg <= 0 || durationSec <= 0) {
      return null;
    }
    final resolvedMet = (met != null && met > 0) ? met : category.defaultMet;
    final hours = durationSec / 3600.0;
    return resolvedMet * weightKg * hours;
  }

  double? estimateWorkoutKcal({
    required List<({double? met, ExerciseCategory category, int durationSec})>
    items,
    required double? weightKg,
    required int fallbackDurationSec,
  }) {
    if (weightKg == null || weightKg <= 0) return null;
    if (items.isEmpty) {
      return estimateKcal(
        met: ExerciseCategory.other.defaultMet,
        category: ExerciseCategory.other,
        weightKg: weightKg,
        durationSec: fallbackDurationSec,
      );
    }

    final withDuration = items.where((item) => item.durationSec > 0).toList();
    if (withDuration.isEmpty) {
      final avgMet =
          items
              .map(
                (item) => (item.met != null && item.met! > 0)
                    ? item.met!
                    : item.category.defaultMet,
              )
              .reduce((a, b) => a + b) /
          items.length;
      return estimateKcal(
        met: avgMet,
        category: ExerciseCategory.other,
        weightKg: weightKg,
        durationSec: fallbackDurationSec,
      );
    }

    var total = 0.0;
    for (final item in withDuration) {
      total +=
          estimateKcal(
            met: item.met,
            category: item.category,
            weightKg: weightKg,
            durationSec: item.durationSec,
          ) ??
          0;
    }
    return total;
  }
}

class FoodMath {
  const FoodMath();

  double scale({
    required double perDefault,
    required double defaultAmount,
    required double amount,
  }) {
    if (defaultAmount <= 0) return 0;
    return perDefault * (amount / defaultAmount);
  }

  double? scaleOptional({
    required double? perDefault,
    required double defaultAmount,
    required double amount,
  }) {
    if (perDefault == null) return null;
    return scale(
      perDefault: perDefault,
      defaultAmount: defaultAmount,
      amount: amount,
    );
  }
}
