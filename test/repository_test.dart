import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myfit/data/db/app_database.dart';
import 'package:myfit/data/models/enums.dart';
import 'package:myfit/data/models/records.dart';
import 'package:myfit/data/repositories/body_repository.dart';
import 'package:myfit/data/repositories/exercise_repository.dart';
import 'package:myfit/data/repositories/food_repository.dart';
import 'package:myfit/data/repositories/meal_repository.dart';
import 'package:myfit/data/repositories/settings_repository.dart';
import 'package:myfit/data/repositories/today_repository.dart';
import 'package:myfit/data/repositories/workout_repository.dart';

void main() {
  late AppDatabase db;
  late ExerciseRepository exercises;
  late WorkoutRepository workouts;
  late FoodRepository foods;
  late MealRepository meals;
  late BodyRepository body;
  late SettingsRepository settings;
  late TodayRepository today;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.seedIfNeeded();
    exercises = ExerciseRepository(db);
    foods = FoodRepository(db);
    workouts = WorkoutRepository(db, exercises: exercises);
    meals = MealRepository(db, foods: foods);
    body = BodyRepository(db);
    settings = SettingsRepository(db);
    today = TodayRepository(
      meals: meals,
      workouts: workouts,
      body: body,
      settings: settings,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds common exercises and foods', () async {
    expect((await exercises.list()).length, greaterThanOrEqualTo(10));
    expect((await foods.list()).any((food) => food.name == '鸡胸肉'), isTrue);
  });

  test('editing a food does not rewrite historical meal snapshots', () async {
    final food = (await foods.search('米饭')).first;
    final day = DateTime(2026, 12, 27);
    await meals.saveMeal(
      day: day,
      mealType: MealType.lunch,
      items: [
        DraftMealItem(
          foodId: food.id,
          name: food.name,
          amount: 150,
          unit: food.defaultUnit,
          kcal: 174,
          proteinG: 3.9,
        ),
      ],
    );

    await foods.save(
      id: food.id,
      name: food.name,
      defaultAmount: food.defaultAmount,
      defaultUnit: food.defaultUnit,
      kcalPerDefault: 200,
      proteinG: food.proteinG,
      carbG: food.carbG,
      fatG: food.fatG,
    );

    final lunch = (await meals.forDay(day)).firstWhere(
      (meal) => meal.mealType == MealType.lunch,
    );
    expect(lunch.items.single.kcal, 174);
    expect((await foods.getById(food.id))!.kcalPerDefault, 200);
  });

  test('today summary adds meal intake and workout burn', () async {
    final day = DateTime(2026, 12, 28, 12);
    final rice = (await foods.search('米饭')).first;
    await meals.saveMeal(
      day: day,
      mealType: MealType.breakfast,
      items: [
        DraftMealItem(
          foodId: rice.id,
          name: rice.name,
          amount: 100,
          unit: 'g',
          kcal: 116,
        ),
      ],
    );
    final run = (await exercises.list()).firstWhere((item) => item.name == '跑步');
    await body.add(type: BodyMetricType.weight, value: 70, measuredAt: day);
    await workouts.backfill(
      startedAt: day,
      durationSec: 1800,
      selected: [run],
      caloriesKcal: 343,
      calorieSource: CalorieSource.estimate,
    );

    final summary = await today.load(day);
    expect(summary.intakeKcal, 116);
    expect(summary.burnedKcal, 343);
    expect(summary.latestWeightKg, 70);
  });

  test('food history search finds snapshot names', () async {
    final food = (await foods.search('鸡胸肉')).first;
    await meals.saveMeal(
      day: DateTime(2026, 12, 26),
      mealType: MealType.dinner,
      items: [
        DraftMealItem(
          foodId: food.id,
          name: food.name,
          amount: 120,
          unit: 'g',
          kcal: 160,
        ),
      ],
    );
    final hits = await meals.searchHistory('鸡胸');
    expect(hits, isNotEmpty);
    expect(hits.first.item.nameSnapshot, '鸡胸肉');
  });

  test('workout timer pause is stored on the in-progress record', () async {
    final run = (await exercises.list()).firstWhere((item) => item.name == '跑步');
    final started = DateTime.now().subtract(const Duration(minutes: 5));
    final workout = await workouts.start(selected: [run], startedAt: started);
    await workouts.pause(
      workout.id,
      now: started.add(const Duration(minutes: 3)),
    );
    final paused = await workouts.getById(workout.id);
    expect(paused!.isPaused, isTrue);
    await workouts.resume(
      workout.id,
      now: started.add(const Duration(minutes: 4)),
    );
    final resumed = await workouts.getById(workout.id);
    expect(resumed!.pausedAccumulatedSec, 60);
    expect(await workouts.inProgress(), isNotNull);
  });
}
