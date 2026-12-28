import 'package:drift/drift.dart';

@DataClassName('ExerciseRow')
class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get measureType => text()();
  RealColumn get defaultMet => real().nullable()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get lastUsedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('WorkoutRow')
class Workouts extends Table {
  TextColumn get id => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get durationSec => integer().withDefault(const Constant(0))();
  IntColumn get pausedAccumulatedSec =>
      integer().withDefault(const Constant(0))();
  DateTimeColumn get pauseStartedAt => dateTime().nullable()();
  TextColumn get timerMode => text().withDefault(const Constant('countUp'))();
  IntColumn get countdownTargetSec => integer().nullable()();
  RealColumn get caloriesKcal => real().nullable()();
  TextColumn get calorieSource => text().nullable()();
  TextColumn get status => text()();
  TextColumn get note => text().nullable()();
  TextColumn get externalHealthId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('WorkoutItemRow')
class WorkoutItems extends Table {
  TextColumn get id => text()();
  TextColumn get workoutId => text()();
  TextColumn get exerciseId => text()();
  TextColumn get exerciseNameSnapshot => text()();
  IntColumn get sortOrder => integer()();
  IntColumn get durationSec => integer().nullable()();
  RealColumn get distanceM => real().nullable()();
  RealColumn get caloriesKcal => real().nullable()();
  TextColumn get calorieSource => text().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('WorkoutSetRow')
class WorkoutSets extends Table {
  TextColumn get id => text()();
  TextColumn get workoutItemId => text()();
  IntColumn get setIndex => integer()();
  IntColumn get reps => integer().nullable()();
  RealColumn get weightKg => real().nullable()();
  IntColumn get durationSec => integer().nullable()();
  IntColumn get restSec => integer().nullable()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('FoodRow')
class Foods extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  RealColumn get defaultAmount => real()();
  TextColumn get defaultUnit => text()();
  RealColumn get kcalPerDefault => real()();
  RealColumn get proteinG => real().nullable()();
  RealColumn get carbG => real().nullable()();
  RealColumn get fatG => real().nullable()();
  DateTimeColumn get lastUsedAt => dateTime().nullable()();
  IntColumn get useCount => integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('MealRow')
class Meals extends Table {
  TextColumn get id => text()();
  DateTimeColumn get date => dateTime()();
  TextColumn get mealType => text()();
  DateTimeColumn get eatenAt => dateTime().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Meal items keep a nutrition snapshot. Editing [Foods] later must not rewrite
/// historical meals.
@DataClassName('MealItemRow')
class MealItems extends Table {
  TextColumn get id => text()();
  TextColumn get mealId => text()();
  TextColumn get foodId => text().nullable()();
  TextColumn get nameSnapshot => text()();
  RealColumn get amount => real()();
  TextColumn get unit => text()();
  RealColumn get kcal => real()();
  RealColumn get proteinG => real().nullable()();
  RealColumn get carbG => real().nullable()();
  RealColumn get fatG => real().nullable()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ReminderRow')
class Reminders extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get mealType => text().nullable()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  TextColumn get timeLocal => text()();
  TextColumn get repeatRule => text()();
  TextColumn get weekdays => text().nullable()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  BoolColumn get skipIfDone => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BodyMetricRow')
class BodyMetrics extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  RealColumn get value => real()();
  TextColumn get unit => text()();
  DateTimeColumn get measuredAt => dateTime()();
  TextColumn get source => text()();
  TextColumn get externalHealthId => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('AppSettingsRow')
class AppSettingsRows extends Table {
  IntColumn get id => integer()();
  RealColumn get defaultWeightKg => real().nullable()();
  TextColumn get weightUnit => text().withDefault(const Constant('kg'))();
  TextColumn get lengthUnit => text().withDefault(const Constant('cm'))();
  RealColumn get dailyKcalTarget => real().nullable()();
  TextColumn get breakfastLabel =>
      text().withDefault(const Constant('早餐'))();
  TextColumn get lunchLabel => text().withDefault(const Constant('午餐'))();
  TextColumn get dinnerLabel => text().withDefault(const Constant('晚餐'))();
  TextColumn get snackLabel => text().withDefault(const Constant('加餐'))();
  BoolColumn get healthSyncEnabled =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get hasCompletedOnboarding =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
