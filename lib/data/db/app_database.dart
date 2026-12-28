import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/enums.dart';
import '../seed/seed_data.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Exercises,
    Workouts,
    WorkoutItems,
    WorkoutSets,
    Foods,
    Meals,
    MealItems,
    Reminders,
    BodyMetrics,
    AppSettingsRows,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  AppDatabase.defaults()
    : super(
        driftDatabase(
          name: 'myfit',
          native: DriftNativeOptions(
            // Application support is more reliable than Documents on Linux
            // desktops used for local verification. iPhone and Android still
            // keep the file inside the app sandbox.
            databaseDirectory: getApplicationSupportDirectory,
          ),
        ),
      );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await into(appSettingsRows).insert(
        AppSettingsRowsCompanion.insert(id: const Value(1)),
      );
    },
  );

  Future<void> seedIfNeeded() async {
    final existing = await (select(exercises)..limit(1)).get();
    if (existing.isNotEmpty) return;

    const uuid = Uuid();
    final now = DateTime.now();
    await batch((batch) {
      for (final item in seedExercises) {
        batch.insert(
          exercises,
          ExercisesCompanion.insert(
            id: uuid.v4(),
            name: item.name,
            category: item.category.name,
            measureType: item.measureType.name,
            defaultMet: Value(item.met),
            isFavorite: Value(item.favorite),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
      for (final item in seedFoods) {
        batch.insert(
          foods,
          FoodsCompanion.insert(
            id: uuid.v4(),
            name: item.name,
            defaultAmount: item.amount,
            defaultUnit: item.unit,
            kcalPerDefault: item.kcal,
            proteinG: Value(item.proteinG),
            carbG: Value(item.carbG),
            fatG: Value(item.fatG),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
  }
}

ExerciseCategory parseCategory(String value) =>
    enumByName(ExerciseCategory.values, value, ExerciseCategory.other);

MeasureType parseMeasureType(String value) =>
    enumByName(MeasureType.values, value, MeasureType.duration);

CalorieSource? parseCalorieSource(String? value) {
  if (value == null) return null;
  return enumByName(CalorieSource.values, value, CalorieSource.estimate);
}

WorkoutStatus parseWorkoutStatus(String value) =>
    enumByName(WorkoutStatus.values, value, WorkoutStatus.completed);

TimerMode parseTimerMode(String value) =>
    enumByName(TimerMode.values, value, TimerMode.countUp);

MealType parseMealType(String value) =>
    enumByName(MealType.values, value, MealType.snack);

ReminderType parseReminderType(String value) =>
    enumByName(ReminderType.values, value, ReminderType.custom);

RepeatRule parseRepeatRule(String value) =>
    enumByName(RepeatRule.values, value, RepeatRule.daily);

BodyMetricType parseBodyMetricType(String value) =>
    enumByName(BodyMetricType.values, value, BodyMetricType.weight);

HealthSource parseHealthSource(String value) =>
    enumByName(HealthSource.values, value, HealthSource.manual);
