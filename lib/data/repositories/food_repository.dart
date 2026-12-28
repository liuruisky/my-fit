import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../models/records.dart';
import '../remote/sync_boundary.dart';
import 'mappers.dart';

class FoodRepository {
  FoodRepository(this._db, {RemoteSyncGateway? sync})
    : _sync = sync ?? const DisabledRemoteSyncGateway();

  final AppDatabase _db;
  final RemoteSyncGateway _sync;
  final _uuid = const Uuid();

  Future<List<Food>> list({bool includeArchived = false}) async {
    final query = _db.select(_db.foods)
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return (await query.get()).map(mapFood).toList();
  }

  Future<List<Food>> recent({int limit = 8}) async {
    final rows =
        await (_db.select(_db.foods)
              ..where((t) => t.isArchived.equals(false))
              ..orderBy([
                (t) => OrderingTerm.desc(t.lastUsedAt),
                (t) => OrderingTerm.desc(t.useCount),
                (t) => OrderingTerm.asc(t.name),
              ])
              ..limit(limit))
            .get();
    return rows.map(mapFood).toList();
  }

  Future<List<Food>> search(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) return list();
    final rows =
        await (_db.select(_db.foods)
              ..where(
                (t) => t.isArchived.equals(false) & t.name.like('%$q%'),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .get();
    return rows.map(mapFood).toList();
  }

  Future<Food?> getById(String id) async {
    final row = await (_db.select(
      _db.foods,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : mapFood(row);
  }

  /// Updating a food changes the library standard only. Historical meal items
  /// keep their snapshots.
  Future<Food> save({
    String? id,
    required String name,
    required double defaultAmount,
    required String defaultUnit,
    required double kcalPerDefault,
    double? proteinG,
    double? carbG,
    double? fatG,
    String? note,
  }) async {
    final now = DateTime.now();
    final foodId = id ?? _uuid.v4();
    if (id == null) {
      await _db
          .into(_db.foods)
          .insert(
            FoodsCompanion.insert(
              id: foodId,
              name: name.trim(),
              defaultAmount: defaultAmount,
              defaultUnit: defaultUnit.trim(),
              kcalPerDefault: kcalPerDefault,
              proteinG: Value(proteinG),
              carbG: Value(carbG),
              fatG: Value(fatG),
              note: Value(note),
              createdAt: now,
              updatedAt: now,
            ),
          );
    } else {
      await (_db.update(_db.foods)..where((t) => t.id.equals(foodId))).write(
        FoodsCompanion(
          name: Value(name.trim()),
          defaultAmount: Value(defaultAmount),
          defaultUnit: Value(defaultUnit.trim()),
          kcalPerDefault: Value(kcalPerDefault),
          proteinG: Value(proteinG),
          carbG: Value(carbG),
          fatG: Value(fatG),
          note: Value(note),
          updatedAt: Value(now),
        ),
      );
    }
    await _sync.pushLocalChanges();
    return (await getById(foodId))!;
  }

  Future<void> markUsed(String id) async {
    final food = await getById(id);
    if (food == null) return;
    await (_db.update(_db.foods)..where((t) => t.id.equals(id))).write(
      FoodsCompanion(
        lastUsedAt: Value(DateTime.now()),
        useCount: Value(food.useCount + 1),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> archive(String id) async {
    await (_db.update(_db.foods)..where((t) => t.id.equals(id))).write(
      FoodsCompanion(
        isArchived: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _sync.pushLocalChanges();
  }
}
