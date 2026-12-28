import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../models/enums.dart';
import '../models/records.dart';
import '../remote/sync_boundary.dart';
import 'mappers.dart';

class ExerciseRepository {
  ExerciseRepository(this._db, {RemoteSyncGateway? sync})
    : _sync = sync ?? const DisabledRemoteSyncGateway();

  final AppDatabase _db;
  final RemoteSyncGateway _sync;
  final _uuid = const Uuid();

  Future<List<Exercise>> list({bool includeArchived = false}) async {
    final query = _db.select(_db.exercises)
      ..orderBy([
        (t) => OrderingTerm.desc(t.isFavorite),
        (t) => OrderingTerm.desc(t.lastUsedAt),
        (t) => OrderingTerm.asc(t.name),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    final rows = await query.get();
    return rows.map(mapExercise).toList();
  }

  Future<List<Exercise>> recent({int limit = 8}) async {
    final rows =
        await (_db.select(_db.exercises)
              ..where((t) => t.isArchived.equals(false))
              ..orderBy([
                (t) => OrderingTerm.desc(t.isFavorite),
                (t) => OrderingTerm.desc(t.lastUsedAt),
                (t) => OrderingTerm.asc(t.name),
              ])
              ..limit(limit))
            .get();
    return rows.map(mapExercise).toList();
  }

  Future<Exercise?> getById(String id) async {
    final row = await (_db.select(
      _db.exercises,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : mapExercise(row);
  }

  Future<Exercise> save({
    String? id,
    required String name,
    required ExerciseCategory category,
    required MeasureType measureType,
    double? defaultMet,
    bool isFavorite = false,
    String? note,
  }) async {
    final now = DateTime.now();
    final exerciseId = id ?? _uuid.v4();
    if (id == null) {
      await _db
          .into(_db.exercises)
          .insert(
            ExercisesCompanion.insert(
              id: exerciseId,
              name: name.trim(),
              category: category.name,
              measureType: measureType.name,
              defaultMet: Value(defaultMet),
              isFavorite: Value(isFavorite),
              note: Value(note),
              createdAt: now,
              updatedAt: now,
            ),
          );
    } else {
      await (_db.update(_db.exercises)..where((t) => t.id.equals(exerciseId)))
          .write(
            ExercisesCompanion(
              name: Value(name.trim()),
              category: Value(category.name),
              measureType: Value(measureType.name),
              defaultMet: Value(defaultMet),
              isFavorite: Value(isFavorite),
              note: Value(note),
              updatedAt: Value(now),
            ),
          );
    }
    await _sync.pushLocalChanges();
    return (await getById(exerciseId))!;
  }

  Future<void> archive(String id) async {
    await (_db.update(_db.exercises)..where((t) => t.id.equals(id))).write(
      ExercisesCompanion(
        isArchived: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _sync.pushLocalChanges();
  }

  Future<void> markUsed(Iterable<String> ids) async {
    final now = DateTime.now();
    for (final id in ids) {
      await (_db.update(_db.exercises)..where((t) => t.id.equals(id))).write(
        ExercisesCompanion(lastUsedAt: Value(now), updatedAt: Value(now)),
      );
    }
  }
}
