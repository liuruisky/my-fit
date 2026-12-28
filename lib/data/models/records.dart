import 'enums.dart';

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.category,
    required this.measureType,
    this.defaultMet,
    required this.isFavorite,
    required this.isArchived,
    this.note,
    this.lastUsedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final ExerciseCategory category;
  final MeasureType measureType;
  final double? defaultMet;
  final bool isFavorite;
  final bool isArchived;
  final String? note;
  final DateTime? lastUsedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class WorkoutSet {
  const WorkoutSet({
    required this.id,
    required this.workoutItemId,
    required this.setIndex,
    this.reps,
    this.weightKg,
    this.durationSec,
    this.restSec,
    required this.completed,
  });

  final String id;
  final String workoutItemId;
  final int setIndex;
  final int? reps;
  final double? weightKg;
  final int? durationSec;
  final int? restSec;
  final bool completed;
}

class WorkoutItem {
  const WorkoutItem({
    required this.id,
    required this.workoutId,
    required this.exerciseId,
    required this.exerciseNameSnapshot,
    required this.sortOrder,
    this.durationSec,
    this.distanceM,
    this.caloriesKcal,
    this.calorieSource,
    this.note,
    this.sets = const [],
  });

  final String id;
  final String workoutId;
  final String exerciseId;
  final String exerciseNameSnapshot;
  final int sortOrder;
  final int? durationSec;
  final double? distanceM;
  final double? caloriesKcal;
  final CalorieSource? calorieSource;
  final String? note;
  final List<WorkoutSet> sets;
}

class Workout {
  const Workout({
    required this.id,
    required this.startedAt,
    this.endedAt,
    required this.durationSec,
    required this.pausedAccumulatedSec,
    this.pauseStartedAt,
    required this.timerMode,
    this.countdownTargetSec,
    this.caloriesKcal,
    this.calorieSource,
    required this.status,
    this.note,
    this.externalHealthId,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
  });

  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSec;
  final int pausedAccumulatedSec;
  final DateTime? pauseStartedAt;
  final TimerMode timerMode;
  final int? countdownTargetSec;
  final double? caloriesKcal;
  final CalorieSource? calorieSource;
  final WorkoutStatus status;
  final String? note;
  final String? externalHealthId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<WorkoutItem> items;

  bool get isPaused => pauseStartedAt != null && status == WorkoutStatus.inProgress;

  String get title {
    if (items.isEmpty) return '训练';
    if (items.length == 1) return items.first.exerciseNameSnapshot;
    return '${items.first.exerciseNameSnapshot} + ${items[1].exerciseNameSnapshot}${items.length > 2 ? ' 等' : ''}';
  }
}

class Food {
  const Food({
    required this.id,
    required this.name,
    required this.defaultAmount,
    required this.defaultUnit,
    required this.kcalPerDefault,
    this.proteinG,
    this.carbG,
    this.fatG,
    this.lastUsedAt,
    required this.useCount,
    required this.isArchived,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final double defaultAmount;
  final String defaultUnit;
  final double kcalPerDefault;
  final double? proteinG;
  final double? carbG;
  final double? fatG;
  final DateTime? lastUsedAt;
  final int useCount;
  final bool isArchived;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class MealItem {
  const MealItem({
    required this.id,
    required this.mealId,
    this.foodId,
    required this.nameSnapshot,
    required this.amount,
    required this.unit,
    required this.kcal,
    this.proteinG,
    this.carbG,
    this.fatG,
    required this.sortOrder,
  });

  final String id;
  final String mealId;
  final String? foodId;
  final String nameSnapshot;
  final double amount;
  final String unit;
  final double kcal;
  final double? proteinG;
  final double? carbG;
  final double? fatG;
  final int sortOrder;
}

class Meal {
  const Meal({
    required this.id,
    required this.date,
    required this.mealType,
    this.eatenAt,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
  });

  final String id;
  final DateTime date;
  final MealType mealType;
  final DateTime? eatenAt;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<MealItem> items;

  double get totalKcal => items.fold(0, (sum, item) => sum + item.kcal);

  double? get totalProtein => _sumOptional(items.map((e) => e.proteinG));
  double? get totalCarb => _sumOptional(items.map((e) => e.carbG));
  double? get totalFat => _sumOptional(items.map((e) => e.fatG));

  String get summary {
    if (items.isEmpty) return '未记录';
    return items.map((e) => e.nameSnapshot).join('、');
  }
}

double? _sumOptional(Iterable<double?> values) {
  final present = values.whereType<double>().toList();
  if (present.isEmpty) return null;
  return present.fold<double>(0, (sum, value) => sum + value);
}

class Reminder {
  const Reminder({
    required this.id,
    required this.type,
    this.mealType,
    required this.title,
    required this.body,
    required this.timeLocal,
    required this.repeatRule,
    this.weekdays = const [],
    required this.enabled,
    required this.skipIfDone,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final ReminderType type;
  final MealType? mealType;
  final String title;
  final String body;
  final String timeLocal;
  final RepeatRule repeatRule;
  final List<int> weekdays;
  final bool enabled;
  final bool skipIfDone;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class BodyMetric {
  const BodyMetric({
    required this.id,
    required this.type,
    required this.value,
    required this.unit,
    required this.measuredAt,
    required this.source,
    this.externalHealthId,
    this.note,
    required this.createdAt,
  });

  final String id;
  final BodyMetricType type;
  final double value;
  final String unit;
  final DateTime measuredAt;
  final HealthSource source;
  final String? externalHealthId;
  final String? note;
  final DateTime createdAt;
}

class AppSettings {
  const AppSettings({
    this.defaultWeightKg,
    this.weightUnit = 'kg',
    this.lengthUnit = 'cm',
    this.dailyKcalTarget,
    this.breakfastLabel = '早餐',
    this.lunchLabel = '午餐',
    this.dinnerLabel = '晚餐',
    this.snackLabel = '加餐',
    this.healthSyncEnabled = false,
    this.hasCompletedOnboarding = false,
  });

  final double? defaultWeightKg;
  final String weightUnit;
  final String lengthUnit;
  final double? dailyKcalTarget;
  final String breakfastLabel;
  final String lunchLabel;
  final String dinnerLabel;
  final String snackLabel;
  final bool healthSyncEnabled;
  final bool hasCompletedOnboarding;

  String mealLabel(MealType type) => switch (type) {
    MealType.breakfast => breakfastLabel,
    MealType.lunch => lunchLabel,
    MealType.dinner => dinnerLabel,
    MealType.snack => snackLabel,
  };

  AppSettings copyWith({
    double? defaultWeightKg,
    bool clearDefaultWeight = false,
    String? weightUnit,
    String? lengthUnit,
    double? dailyKcalTarget,
    bool clearDailyKcalTarget = false,
    String? breakfastLabel,
    String? lunchLabel,
    String? dinnerLabel,
    String? snackLabel,
    bool? healthSyncEnabled,
    bool? hasCompletedOnboarding,
  }) {
    return AppSettings(
      defaultWeightKg: clearDefaultWeight
          ? null
          : (defaultWeightKg ?? this.defaultWeightKg),
      weightUnit: weightUnit ?? this.weightUnit,
      lengthUnit: lengthUnit ?? this.lengthUnit,
      dailyKcalTarget: clearDailyKcalTarget
          ? null
          : (dailyKcalTarget ?? this.dailyKcalTarget),
      breakfastLabel: breakfastLabel ?? this.breakfastLabel,
      lunchLabel: lunchLabel ?? this.lunchLabel,
      dinnerLabel: dinnerLabel ?? this.dinnerLabel,
      snackLabel: snackLabel ?? this.snackLabel,
      healthSyncEnabled: healthSyncEnabled ?? this.healthSyncEnabled,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
    );
  }
}

class TodaySummary {
  const TodaySummary({
    required this.date,
    required this.intakeKcal,
    required this.burnedKcal,
    this.latestWeightKg,
    this.latestWeightAt,
    required this.meals,
    required this.workouts,
    this.dailyKcalTarget,
  });

  final DateTime date;
  final double intakeKcal;
  final double burnedKcal;
  final double? latestWeightKg;
  final DateTime? latestWeightAt;
  final List<Meal> meals;
  final List<Workout> workouts;
  final double? dailyKcalTarget;
}

class FoodSearchHit {
  const FoodSearchHit({
    required this.date,
    required this.mealType,
    required this.item,
  });

  final DateTime date;
  final MealType mealType;
  final MealItem item;
}

class DraftMealItem {
  DraftMealItem({
    this.foodId,
    required this.name,
    required this.amount,
    required this.unit,
    required this.kcal,
    this.proteinG,
    this.carbG,
    this.fatG,
  });

  String? foodId;
  String name;
  double amount;
  String unit;
  double kcal;
  double? proteinG;
  double? carbG;
  double? fatG;
}
