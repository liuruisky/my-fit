import '../models/enums.dart';

class SeedExercise {
  const SeedExercise({
    required this.name,
    required this.category,
    required this.measureType,
    required this.met,
    this.favorite = false,
  });

  final String name;
  final ExerciseCategory category;
  final MeasureType measureType;
  final double met;
  final bool favorite;
}

class SeedFood {
  const SeedFood({
    required this.name,
    required this.amount,
    required this.unit,
    required this.kcal,
    this.proteinG,
    this.carbG,
    this.fatG,
  });

  final String name;
  final double amount;
  final String unit;
  final double kcal;
  final double? proteinG;
  final double? carbG;
  final double? fatG;
}

const seedExercises = [
  SeedExercise(
    name: '跑步',
    category: ExerciseCategory.cardio,
    measureType: MeasureType.duration,
    met: 9.8,
    favorite: true,
  ),
  SeedExercise(
    name: '快走',
    category: ExerciseCategory.cardio,
    measureType: MeasureType.duration,
    met: 4.3,
    favorite: true,
  ),
  SeedExercise(
    name: '骑行',
    category: ExerciseCategory.cardio,
    measureType: MeasureType.duration,
    met: 7.5,
  ),
  SeedExercise(
    name: '游泳',
    category: ExerciseCategory.cardio,
    measureType: MeasureType.duration,
    met: 8.0,
  ),
  SeedExercise(
    name: '跳绳',
    category: ExerciseCategory.cardio,
    measureType: MeasureType.duration,
    met: 11.0,
  ),
  SeedExercise(
    name: '椭圆机',
    category: ExerciseCategory.cardio,
    measureType: MeasureType.duration,
    met: 5.0,
  ),
  SeedExercise(
    name: '深蹲',
    category: ExerciseCategory.strength,
    measureType: MeasureType.setsReps,
    met: 5.0,
    favorite: true,
  ),
  SeedExercise(
    name: '俯卧撑',
    category: ExerciseCategory.strength,
    measureType: MeasureType.setsReps,
    met: 3.8,
    favorite: true,
  ),
  SeedExercise(
    name: '卧推',
    category: ExerciseCategory.strength,
    measureType: MeasureType.setsReps,
    met: 5.0,
  ),
  SeedExercise(
    name: '硬拉',
    category: ExerciseCategory.strength,
    measureType: MeasureType.setsReps,
    met: 6.0,
  ),
  SeedExercise(
    name: '引体向上',
    category: ExerciseCategory.strength,
    measureType: MeasureType.setsReps,
    met: 8.0,
  ),
  SeedExercise(
    name: '平板支撑',
    category: ExerciseCategory.strength,
    measureType: MeasureType.duration,
    met: 3.8,
  ),
  SeedExercise(
    name: '拉伸',
    category: ExerciseCategory.flexibility,
    measureType: MeasureType.duration,
    met: 2.5,
  ),
  SeedExercise(
    name: '瑜伽',
    category: ExerciseCategory.flexibility,
    measureType: MeasureType.duration,
    met: 3.0,
  ),
];

const seedFoods = [
  SeedFood(
    name: '米饭',
    amount: 100,
    unit: 'g',
    kcal: 116,
    proteinG: 2.6,
    carbG: 25.9,
    fatG: 0.3,
  ),
  SeedFood(
    name: '燕麦',
    amount: 50,
    unit: 'g',
    kcal: 190,
    proteinG: 6.5,
    carbG: 33,
    fatG: 3.5,
  ),
  SeedFood(
    name: '鸡蛋',
    amount: 1,
    unit: '个',
    kcal: 80,
    proteinG: 7,
    carbG: 0.6,
    fatG: 5.3,
  ),
  SeedFood(
    name: '牛奶',
    amount: 250,
    unit: 'ml',
    kcal: 150,
    proteinG: 8,
    carbG: 12,
    fatG: 8,
  ),
  SeedFood(
    name: '鸡胸肉',
    amount: 100,
    unit: 'g',
    kcal: 133,
    proteinG: 31,
    carbG: 0,
    fatG: 1.2,
  ),
  SeedFood(
    name: '香蕉',
    amount: 1,
    unit: '个',
    kcal: 90,
    proteinG: 1.1,
    carbG: 23,
    fatG: 0.3,
  ),
  SeedFood(
    name: '苹果',
    amount: 1,
    unit: '个',
    kcal: 80,
    proteinG: 0.4,
    carbG: 21,
    fatG: 0.2,
  ),
  SeedFood(
    name: '西兰花',
    amount: 100,
    unit: 'g',
    kcal: 34,
    proteinG: 2.8,
    carbG: 7,
    fatG: 0.4,
  ),
  SeedFood(
    name: '酸奶',
    amount: 1,
    unit: '杯',
    kcal: 110,
    proteinG: 8,
    carbG: 12,
    fatG: 3,
  ),
  SeedFood(
    name: '全麦面包',
    amount: 1,
    unit: '片',
    kcal: 80,
    proteinG: 4,
    carbG: 14,
    fatG: 1.2,
  ),
  SeedFood(
    name: '豆腐',
    amount: 100,
    unit: 'g',
    kcal: 80,
    proteinG: 8,
    carbG: 2,
    fatG: 4.2,
  ),
  SeedFood(
    name: '牛肉',
    amount: 100,
    unit: 'g',
    kcal: 125,
    proteinG: 20,
    carbG: 0,
    fatG: 4.5,
  ),
  SeedFood(
    name: '红薯',
    amount: 100,
    unit: 'g',
    kcal: 86,
    proteinG: 1.6,
    carbG: 20,
    fatG: 0.1,
  ),
  SeedFood(
    name: '面条',
    amount: 100,
    unit: 'g',
    kcal: 110,
    proteinG: 3.5,
    carbG: 22,
    fatG: 0.5,
  ),
];
