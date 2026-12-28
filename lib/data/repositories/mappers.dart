import '../db/app_database.dart';
import '../models/records.dart';

Exercise mapExercise(ExerciseRow row) => Exercise(
  id: row.id,
  name: row.name,
  category: parseCategory(row.category),
  measureType: parseMeasureType(row.measureType),
  defaultMet: row.defaultMet,
  isFavorite: row.isFavorite,
  isArchived: row.isArchived,
  note: row.note,
  lastUsedAt: row.lastUsedAt,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
);

WorkoutSet mapSet(WorkoutSetRow row) => WorkoutSet(
  id: row.id,
  workoutItemId: row.workoutItemId,
  setIndex: row.setIndex,
  reps: row.reps,
  weightKg: row.weightKg,
  durationSec: row.durationSec,
  restSec: row.restSec,
  completed: row.completed,
);

WorkoutItem mapWorkoutItem(WorkoutItemRow row, {List<WorkoutSet> sets = const []}) =>
    WorkoutItem(
      id: row.id,
      workoutId: row.workoutId,
      exerciseId: row.exerciseId,
      exerciseNameSnapshot: row.exerciseNameSnapshot,
      sortOrder: row.sortOrder,
      durationSec: row.durationSec,
      distanceM: row.distanceM,
      caloriesKcal: row.caloriesKcal,
      calorieSource: parseCalorieSource(row.calorieSource),
      note: row.note,
      sets: sets,
    );

Workout mapWorkout(WorkoutRow row, {List<WorkoutItem> items = const []}) => Workout(
  id: row.id,
  startedAt: row.startedAt,
  endedAt: row.endedAt,
  durationSec: row.durationSec,
  pausedAccumulatedSec: row.pausedAccumulatedSec,
  pauseStartedAt: row.pauseStartedAt,
  timerMode: parseTimerMode(row.timerMode),
  countdownTargetSec: row.countdownTargetSec,
  caloriesKcal: row.caloriesKcal,
  calorieSource: parseCalorieSource(row.calorieSource),
  status: parseWorkoutStatus(row.status),
  note: row.note,
  externalHealthId: row.externalHealthId,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
  items: items,
);

Food mapFood(FoodRow row) => Food(
  id: row.id,
  name: row.name,
  defaultAmount: row.defaultAmount,
  defaultUnit: row.defaultUnit,
  kcalPerDefault: row.kcalPerDefault,
  proteinG: row.proteinG,
  carbG: row.carbG,
  fatG: row.fatG,
  lastUsedAt: row.lastUsedAt,
  useCount: row.useCount,
  isArchived: row.isArchived,
  note: row.note,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
);

MealItem mapMealItem(MealItemRow row) => MealItem(
  id: row.id,
  mealId: row.mealId,
  foodId: row.foodId,
  nameSnapshot: row.nameSnapshot,
  amount: row.amount,
  unit: row.unit,
  kcal: row.kcal,
  proteinG: row.proteinG,
  carbG: row.carbG,
  fatG: row.fatG,
  sortOrder: row.sortOrder,
);

Meal mapMeal(MealRow row, {List<MealItem> items = const []}) => Meal(
  id: row.id,
  date: row.date,
  mealType: parseMealType(row.mealType),
  eatenAt: row.eatenAt,
  note: row.note,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
  items: items,
);

Reminder mapReminder(ReminderRow row) => Reminder(
  id: row.id,
  type: parseReminderType(row.type),
  mealType: row.mealType == null ? null : parseMealType(row.mealType!),
  title: row.title,
  body: row.body,
  timeLocal: row.timeLocal,
  repeatRule: parseRepeatRule(row.repeatRule),
  weekdays: (row.weekdays ?? '')
      .split(',')
      .where((part) => part.isNotEmpty)
      .map(int.parse)
      .toList(),
  enabled: row.enabled,
  skipIfDone: row.skipIfDone,
  createdAt: row.createdAt,
  updatedAt: row.updatedAt,
);

BodyMetric mapBodyMetric(BodyMetricRow row) => BodyMetric(
  id: row.id,
  type: parseBodyMetricType(row.type),
  value: row.value,
  unit: row.unit,
  measuredAt: row.measuredAt,
  source: parseHealthSource(row.source),
  externalHealthId: row.externalHealthId,
  note: row.note,
  createdAt: row.createdAt,
);

AppSettings mapSettings(AppSettingsRow row) => AppSettings(
  defaultWeightKg: row.defaultWeightKg,
  weightUnit: row.weightUnit,
  lengthUnit: row.lengthUnit,
  dailyKcalTarget: row.dailyKcalTarget,
  breakfastLabel: row.breakfastLabel,
  lunchLabel: row.lunchLabel,
  dinnerLabel: row.dinnerLabel,
  snackLabel: row.snackLabel,
  healthSyncEnabled: row.healthSyncEnabled,
  hasCompletedOnboarding: row.hasCompletedOnboarding,
);
