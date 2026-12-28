import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../shared/formatters.dart';
import '../db/app_database.dart';
import '../models/enums.dart';
import '../models/records.dart';
import '../remote/sync_boundary.dart';
import 'food_repository.dart';
import 'mappers.dart';

class MealRepository {
  MealRepository(
    this._db, {
    required this.foods,
    RemoteSyncGateway? sync,
  }) : _sync = sync ?? const DisabledRemoteSyncGateway();

  final AppDatabase _db;
  final FoodRepository foods;
  final RemoteSyncGateway _sync;
  final _uuid = const Uuid();

  Future<List<Meal>> forDay(DateTime day) async {
    final start = dateOnly(day);
    final rows =
        await (_db.select(_db.meals)
              ..where((t) => t.date.equals(start))
              ..orderBy([(t) => OrderingTerm.asc(t.mealType)]))
            .get();
    final meals = <Meal>[];
    for (final type in MealType.values) {
      MealRow? row;
      for (final candidate in rows) {
        if (candidate.mealType == type.name) {
          row = candidate;
          break;
        }
      }
      if (row == null) {
        meals.add(
          Meal(
            id: '',
            date: start,
            mealType: type,
            createdAt: start,
            updatedAt: start,
          ),
        );
      } else {
        meals.add(await _hydrate(row));
      }
    }
    return meals;
  }

  Future<Meal?> getById(String id) async {
    if (id.isEmpty) return null;
    final row = await (_db.select(
      _db.meals,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    return _hydrate(row);
  }

  Future<Meal> saveMeal({
    required DateTime day,
    required MealType mealType,
    required List<DraftMealItem> items,
    DateTime? eatenAt,
    String? note,
  }) async {
    final start = dateOnly(day);
    final now = DateTime.now();
    final existing =
        await (_db.select(_db.meals)..where(
              (t) => t.date.equals(start) & t.mealType.equals(mealType.name),
            ))
            .getSingleOrNull();
    final mealId = existing?.id ?? _uuid.v4();

    await _db.transaction(() async {
      if (existing == null) {
        await _db
            .into(_db.meals)
            .insert(
              MealsCompanion.insert(
                id: mealId,
                date: start,
                mealType: mealType.name,
                eatenAt: Value(eatenAt ?? now),
                note: Value(note),
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        await (_db.update(_db.meals)..where((t) => t.id.equals(mealId))).write(
          MealsCompanion(
            eatenAt: Value(eatenAt ?? existing.eatenAt ?? now),
            note: Value(note ?? existing.note),
            updatedAt: Value(now),
          ),
        );
        await (_db.delete(
          _db.mealItems,
        )..where((t) => t.mealId.equals(mealId))).go();
      }

      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        await _db
            .into(_db.mealItems)
            .insert(
              MealItemsCompanion.insert(
                id: _uuid.v4(),
                mealId: mealId,
                foodId: Value(item.foodId),
                nameSnapshot: item.name,
                amount: item.amount,
                unit: item.unit,
                kcal: item.kcal,
                proteinG: Value(item.proteinG),
                carbG: Value(item.carbG),
                fatG: Value(item.fatG),
                sortOrder: i,
              ),
            );
        if (item.foodId != null) {
          await foods.markUsed(item.foodId!);
        }
      }
    });
    await _sync.pushLocalChanges();
    return (await getById(mealId))!;
  }

  Future<void> deleteMeal(String mealId) async {
    await _db.transaction(() async {
      await (_db.delete(_db.mealItems)..where((t) => t.mealId.equals(mealId)))
          .go();
      await (_db.delete(_db.meals)..where((t) => t.id.equals(mealId))).go();
    });
    await _sync.pushLocalChanges();
  }

  Future<double> intakeForDay(DateTime day) async {
    final meals = await forDay(day);
    return meals.fold<double>(0, (sum, meal) => sum + meal.totalKcal);
  }

  Future<List<FoodSearchHit>> searchHistory(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) return const [];
    final itemRows = await (_db.select(
      _db.mealItems,
    )..where((t) => t.nameSnapshot.like('%$q%'))).get();
    final hits = <FoodSearchHit>[];
    for (final item in itemRows) {
      final meal = await (_db.select(
        _db.meals,
      )..where((t) => t.id.equals(item.mealId))).getSingleOrNull();
      if (meal == null) continue;
      hits.add(
        FoodSearchHit(
          date: meal.date,
          mealType: parseMealType(meal.mealType),
          item: mapMealItem(item),
        ),
      );
    }
    hits.sort((a, b) => b.date.compareTo(a.date));
    return hits;
  }

  Future<List<({DateTime date, double kcal})>> dailyIntake({
    required DateTime from,
    required DateTime to,
  }) async {
    final start = dateOnly(from);
    final end = dateOnly(to).add(const Duration(days: 1));
    final meals =
        await (_db.select(_db.meals)..where(
              (t) =>
                  t.date.isBiggerOrEqualValue(start) &
                  t.date.isSmallerThanValue(end),
            ))
            .get();
    final totals = <String, double>{};
    for (final meal in meals) {
      final items = await (_db.select(
        _db.mealItems,
      )..where((t) => t.mealId.equals(meal.id))).get();
      final key = dayKeyFormat.format(meal.date);
      totals[key] =
          (totals[key] ?? 0) + items.fold<double>(0, (sum, i) => sum + i.kcal);
    }
    final result = <({DateTime date, double kcal})>[];
    for (var day = start; day.isBefore(end); day = day.add(const Duration(days: 1))) {
      result.add((date: day, kcal: totals[dayKeyFormat.format(day)] ?? 0));
    }
    return result;
  }

  Future<Meal> _hydrate(MealRow row) async {
    final items =
        await (_db.select(_db.mealItems)
              ..where((t) => t.mealId.equals(row.id))
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    return mapMeal(row, items: items.map(mapMealItem).toList());
  }
}
