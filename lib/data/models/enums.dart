/// Shared enumerations for local records.
///
/// Health-related values [CalorieSource.appleHealth] and
/// [CalorieSource.healthConnect] are stored so P1 can import system health
/// later. This MVP only writes [estimate] and [manual].
library;

enum ExerciseCategory { cardio, strength, flexibility, other }

enum MeasureType { duration, reps, setsReps }

enum CalorieSource { estimate, manual, appleHealth, healthConnect }

enum WorkoutStatus { inProgress, completed, cancelled }

enum TimerMode { countUp, countDown }

enum MealType { breakfast, lunch, dinner, snack }

enum ReminderType { workout, meal, weigh, custom }

enum RepeatRule { once, daily, weekly }

enum BodyMetricType { weight, bodyFat, waist, hip, chest, arm, thigh, height }

enum HealthSource { manual, appleHealth, healthConnect }

T enumByName<T extends Enum>(List<T> values, String name, T fallback) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return fallback;
}

extension ExerciseCategoryLabel on ExerciseCategory {
  String get label => switch (this) {
    ExerciseCategory.cardio => '有氧',
    ExerciseCategory.strength => '力量',
    ExerciseCategory.flexibility => '柔韧',
    ExerciseCategory.other => '其他',
  };

  double get defaultMet => switch (this) {
    ExerciseCategory.cardio => 7.0,
    ExerciseCategory.strength => 5.0,
    ExerciseCategory.flexibility => 2.5,
    ExerciseCategory.other => 4.0,
  };
}

extension MeasureTypeLabel on MeasureType {
  String get label => switch (this) {
    MeasureType.duration => '时长',
    MeasureType.reps => '次数',
    MeasureType.setsReps => '组数',
  };
}

extension CalorieSourceLabel on CalorieSource {
  String get label => switch (this) {
    CalorieSource.estimate => '估算',
    CalorieSource.manual => '手动',
    CalorieSource.appleHealth => '苹果健康',
    CalorieSource.healthConnect => 'Health Connect',
  };
}

extension MealTypeLabel on MealType {
  String get defaultLabel => switch (this) {
    MealType.breakfast => '早餐',
    MealType.lunch => '午餐',
    MealType.dinner => '晚餐',
    MealType.snack => '加餐',
  };
}

extension ReminderTypeLabel on ReminderType {
  String get label => switch (this) {
    ReminderType.workout => '锻炼',
    ReminderType.meal => '记餐',
    ReminderType.weigh => '称重',
    ReminderType.custom => '自定义',
  };
}

extension RepeatRuleLabel on RepeatRule {
  String get label => switch (this) {
    RepeatRule.once => '一次',
    RepeatRule.daily => '每天',
    RepeatRule.weekly => '每周',
  };
}

extension BodyMetricTypeLabel on BodyMetricType {
  String get label => switch (this) {
    BodyMetricType.weight => '体重',
    BodyMetricType.bodyFat => '体脂率',
    BodyMetricType.waist => '腰围',
    BodyMetricType.hip => '臀围',
    BodyMetricType.chest => '胸围',
    BodyMetricType.arm => '臂围',
    BodyMetricType.thigh => '腿围',
    BodyMetricType.height => '身高',
  };

  String get unit => switch (this) {
    BodyMetricType.weight => 'kg',
    BodyMetricType.bodyFat => '%',
    BodyMetricType.height => 'cm',
    _ => 'cm',
  };

  bool get isMeasurement =>
      this != BodyMetricType.weight &&
      this != BodyMetricType.bodyFat &&
      this != BodyMetricType.height;
}

const measurementTypes = [
  BodyMetricType.waist,
  BodyMetricType.hip,
  BodyMetricType.chest,
  BodyMetricType.arm,
  BodyMetricType.thigh,
];
