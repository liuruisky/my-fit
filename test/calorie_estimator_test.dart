import 'package:flutter_test/flutter_test.dart';
import 'package:myfit/data/models/enums.dart';
import 'package:myfit/shared/calorie_estimator.dart';

void main() {
  const estimator = CalorieEstimator();

  test('MET estimate uses weight and duration', () {
    final kcal = estimator.estimateKcal(
      met: 9.8,
      category: ExerciseCategory.cardio,
      weightKg: 70,
      durationSec: 1800,
    );
    expect(kcal, closeTo(9.8 * 70 * 0.5, 0.001));
  });

  test('missing weight leaves estimate empty', () {
    expect(
      estimator.estimateKcal(
        met: 8,
        category: ExerciseCategory.cardio,
        weightKg: null,
        durationSec: 1800,
      ),
      isNull,
    );
  });

  test('food math scales by portion', () {
    const math = FoodMath();
    expect(
      math.scale(perDefault: 116, defaultAmount: 100, amount: 150),
      closeTo(174, 0.001),
    );
  });
}
