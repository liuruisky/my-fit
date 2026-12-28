import '../../shared/formatters.dart';
import '../models/enums.dart';
import '../models/records.dart';
import 'body_repository.dart';
import 'meal_repository.dart';
import 'settings_repository.dart';
import 'workout_repository.dart';

class TodayRepository {
  TodayRepository({
    required this.meals,
    required this.workouts,
    required this.body,
    required this.settings,
  });

  final MealRepository meals;
  final WorkoutRepository workouts;
  final BodyRepository body;
  final SettingsRepository settings;

  Future<TodaySummary> load(DateTime day) async {
    final date = dateOnly(day);
    final mealList = await meals.forDay(date);
    final workoutList = await workouts.forDay(date);
    final weight = await body.latestOnDay(BodyMetricType.weight, date) ??
        (isSameDay(date, DateTime.now())
            ? await body.latest(BodyMetricType.weight)
            : null);
    final appSettings = await settings.get();
    return TodaySummary(
      date: date,
      intakeKcal: mealList.fold(0, (sum, meal) => sum + meal.totalKcal),
      burnedKcal: workoutList.fold(
        0,
        (sum, workout) => sum + (workout.caloriesKcal ?? 0),
      ),
      latestWeightKg: weight?.value,
      latestWeightAt: weight?.measuredAt,
      meals: mealList,
      workouts: workoutList,
      dailyKcalTarget: appSettings.dailyKcalTarget,
    );
  }
}
