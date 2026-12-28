import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../shared/calorie_estimator.dart';
import '../../timing/workout_clock.dart';
import '../db/app_database.dart';
import '../models/enums.dart';
import '../models/records.dart';
import '../remote/sync_boundary.dart';
import 'exercise_repository.dart';
import 'mappers.dart';

class WorkoutRepository {
  WorkoutRepository(
    this._db, {
    required this.exercises,
    RemoteSyncGateway? sync,
    this.estimator = const CalorieEstimator(),
    this.clock = const WorkoutClock(),
  }) : _sync = sync ?? const DisabledRemoteSyncGateway();

  final AppDatabase _db;
  final ExerciseRepository exercises;
  final RemoteSyncGateway _sync;
  final CalorieEstimator estimator;
  final WorkoutClock clock;
  final _uuid = const Uuid();

  Future<Workout?> inProgress() async {
    final row =
        await (_db.select(_db.workouts)
              ..where((t) => t.status.equals(WorkoutStatus.inProgress.name))
              ..limit(1))
            .getSingleOrNull();
    if (row == null) return null;
    return _hydrate(row);
  }

  Future<List<Workout>> listRecent({int limit = 40}) async {
    final rows =
        await (_db.select(_db.workouts)
              ..where((t) => t.status.equals(WorkoutStatus.completed.name))
              ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
              ..limit(limit))
            .get();
    return Future.wait(rows.map(_hydrate));
  }

  Future<List<Workout>> forDay(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final rows =
        await (_db.select(_db.workouts)
              ..where(
                (t) =>
                    t.status.equals(WorkoutStatus.completed.name) &
                    t.startedAt.isBiggerOrEqualValue(start) &
                    t.startedAt.isSmallerThanValue(end),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.startedAt)]))
            .get();
    return Future.wait(rows.map(_hydrate));
  }

  Future<Workout?> getById(String id) async {
    final row = await (_db.select(
      _db.workouts,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    return _hydrate(row);
  }

  Future<Workout> start({
    required List<Exercise> selected,
    TimerMode timerMode = TimerMode.countUp,
    int? countdownTargetSec,
    DateTime? startedAt,
  }) async {
    final existing = await inProgress();
    if (existing != null) {
      throw StateError('已有进行中的训练');
    }
    if (selected.isEmpty) {
      throw ArgumentError('至少选择一个动作');
    }
    final now = startedAt ?? DateTime.now();
    final id = _uuid.v4();
    await _db.transaction(() async {
      await _db
          .into(_db.workouts)
          .insert(
            WorkoutsCompanion.insert(
              id: id,
              startedAt: now,
              timerMode: Value(timerMode.name),
              countdownTargetSec: Value(countdownTargetSec),
              status: WorkoutStatus.inProgress.name,
              createdAt: now,
              updatedAt: now,
            ),
          );
      for (var i = 0; i < selected.length; i++) {
        final exercise = selected[i];
        await _db
            .into(_db.workoutItems)
            .insert(
              WorkoutItemsCompanion.insert(
                id: _uuid.v4(),
                workoutId: id,
                exerciseId: exercise.id,
                exerciseNameSnapshot: exercise.name,
                sortOrder: i,
              ),
            );
      }
    });
    await exercises.markUsed(selected.map((e) => e.id));
    await _sync.pushLocalChanges();
    return (await getById(id))!;
  }

  Future<Workout> addExercise(String workoutId, Exercise exercise) async {
    final workout = await getById(workoutId);
    if (workout == null) throw StateError('训练不存在');
    await _db
        .into(_db.workoutItems)
        .insert(
          WorkoutItemsCompanion.insert(
            id: _uuid.v4(),
            workoutId: workoutId,
            exerciseId: exercise.id,
            exerciseNameSnapshot: exercise.name,
            sortOrder: workout.items.length,
          ),
        );
    await exercises.markUsed([exercise.id]);
    await _touch(workoutId);
    return (await getById(workoutId))!;
  }

  Future<void> pause(String workoutId, {DateTime? now}) async {
    final workout = await getById(workoutId);
    if (workout == null || workout.status != WorkoutStatus.inProgress) return;
    if (workout.pauseStartedAt != null) return;
    await (_db.update(_db.workouts)..where((t) => t.id.equals(workoutId))).write(
      WorkoutsCompanion(
        pauseStartedAt: Value(now ?? DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> resume(String workoutId, {DateTime? now}) async {
    final workout = await getById(workoutId);
    if (workout == null || workout.pauseStartedAt == null) return;
    final current = now ?? DateTime.now();
    final extra = current.difference(workout.pauseStartedAt!).inSeconds;
    await (_db.update(_db.workouts)..where((t) => t.id.equals(workoutId))).write(
      WorkoutsCompanion(
        pausedAccumulatedSec: Value(workout.pausedAccumulatedSec + extra),
        pauseStartedAt: const Value(null),
        updatedAt: Value(current),
      ),
    );
  }

  Future<WorkoutSet> addSet({
    required String workoutItemId,
    int? reps,
    double? weightKg,
    int? durationSec,
  }) async {
    final existing = await (_db.select(
      _db.workoutSets,
    )..where((t) => t.workoutItemId.equals(workoutItemId))).get();
    final id = _uuid.v4();
    await _db
        .into(_db.workoutSets)
        .insert(
          WorkoutSetsCompanion.insert(
            id: id,
            workoutItemId: workoutItemId,
            setIndex: existing.length + 1,
            reps: Value(reps),
            weightKg: Value(weightKg),
            durationSec: Value(durationSec),
            completed: const Value(true),
          ),
        );
    final row = await (_db.select(
      _db.workoutSets,
    )..where((t) => t.id.equals(id))).getSingle();
    return mapSet(row);
  }

  Future<void> updateItem({
    required String itemId,
    int? durationSec,
    double? distanceM,
    String? note,
  }) async {
    await (_db.update(_db.workoutItems)..where((t) => t.id.equals(itemId))).write(
      WorkoutItemsCompanion(
        durationSec: Value(durationSec),
        distanceM: Value(distanceM),
        note: Value(note),
      ),
    );
  }

  int liveDurationSec(Workout workout, {DateTime? now}) {
    if (workout.status != WorkoutStatus.inProgress) {
      return workout.durationSec;
    }
    return clock.elapsedSec(
      startedAt: workout.startedAt,
      now: now ?? DateTime.now(),
      pausedAccumulatedSec: workout.pausedAccumulatedSec,
      pauseStartedAt: workout.pauseStartedAt,
    );
  }

  Future<double?> estimateCalories({
    required Workout workout,
    required int durationSec,
    required double? weightKg,
  }) async {
    final items = <({double? met, ExerciseCategory category, int durationSec})>[];
    for (final item in workout.items) {
      final exercise = await exercises.getById(item.exerciseId);
      items.add((
        met: exercise?.defaultMet,
        category: exercise?.category ?? ExerciseCategory.other,
        durationSec: item.durationSec ?? 0,
      ));
    }
    return estimator.estimateWorkoutKcal(
      items: items,
      weightKg: weightKg,
      fallbackDurationSec: durationSec,
    );
  }

  Future<Workout> complete({
    required String workoutId,
    required int durationSec,
    double? caloriesKcal,
    required CalorieSource calorieSource,
    String? note,
    DateTime? endedAt,
  }) async {
    final now = endedAt ?? DateTime.now();
    await (_db.update(_db.workouts)..where((t) => t.id.equals(workoutId))).write(
      WorkoutsCompanion(
        endedAt: Value(now),
        durationSec: Value(durationSec),
        pauseStartedAt: const Value(null),
        caloriesKcal: Value(caloriesKcal),
        calorieSource: Value(calorieSource.name),
        status: Value(WorkoutStatus.completed.name),
        note: Value(note),
        updatedAt: Value(now),
      ),
    );
    await _sync.pushLocalChanges();
    return (await getById(workoutId))!;
  }

  Future<Workout> backfill({
    required DateTime startedAt,
    required int durationSec,
    required List<Exercise> selected,
    double? caloriesKcal,
    required CalorieSource calorieSource,
    String? note,
    Map<String, List<({int? reps, double? weightKg})>> setsByExerciseId =
        const {},
    Map<String, double?> distanceByExerciseId = const {},
  }) async {
    if (selected.isEmpty) throw ArgumentError('至少选择一个动作');
    final endedAt = startedAt.add(Duration(seconds: durationSec));
    final workout = await start(
      selected: selected,
      startedAt: startedAt,
    );
    for (final item in workout.items) {
      final sets = setsByExerciseId[item.exerciseId] ?? const [];
      for (final set in sets) {
        await addSet(
          workoutItemId: item.id,
          reps: set.reps,
          weightKg: set.weightKg,
        );
      }
      final distance = distanceByExerciseId[item.exerciseId];
      if (distance != null) {
        await updateItem(itemId: item.id, distanceM: distance);
      }
    }
    return complete(
      workoutId: workout.id,
      durationSec: durationSec,
      caloriesKcal: caloriesKcal,
      calorieSource: calorieSource,
      note: note,
      endedAt: endedAt,
    );
  }

  Future<Workout> updateCompleted({
    required String workoutId,
    required DateTime startedAt,
    required int durationSec,
    double? caloriesKcal,
    required CalorieSource calorieSource,
    String? note,
  }) async {
    await (_db.update(_db.workouts)..where((t) => t.id.equals(workoutId))).write(
      WorkoutsCompanion(
        startedAt: Value(startedAt),
        endedAt: Value(startedAt.add(Duration(seconds: durationSec))),
        durationSec: Value(durationSec),
        caloriesKcal: Value(caloriesKcal),
        calorieSource: Value(calorieSource.name),
        note: Value(note),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _sync.pushLocalChanges();
    return (await getById(workoutId))!;
  }

  Future<void> delete(String workoutId) async {
    await _db.transaction(() async {
      final items = await (_db.select(
        _db.workoutItems,
      )..where((t) => t.workoutId.equals(workoutId))).get();
      for (final item in items) {
        await (_db.delete(
          _db.workoutSets,
        )..where((t) => t.workoutItemId.equals(item.id))).go();
      }
      await (_db.delete(
        _db.workoutItems,
      )..where((t) => t.workoutId.equals(workoutId))).go();
      await (_db.delete(_db.workouts)..where((t) => t.id.equals(workoutId))).go();
    });
    await _sync.pushLocalChanges();
  }

  Future<void> cancelInProgress(String workoutId) async {
    await delete(workoutId);
  }

  Future<({int count, int durationSec})> weekStats({DateTime? now}) async {
    final current = now ?? DateTime.now();
    final start = DateTime(
      current.year,
      current.month,
      current.day,
    ).subtract(Duration(days: current.weekday - 1));
    final rows =
        await (_db.select(_db.workouts)..where(
              (t) =>
                  t.status.equals(WorkoutStatus.completed.name) &
                  t.startedAt.isBiggerOrEqualValue(start),
            ))
            .get();
    final duration = rows.fold<int>(0, (sum, row) => sum + row.durationSec);
    return (count: rows.length, durationSec: duration);
  }

  Future<Workout> _hydrate(WorkoutRow row) async {
    final itemRows =
        await (_db.select(_db.workoutItems)
              ..where((t) => t.workoutId.equals(row.id))
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    final items = <WorkoutItem>[];
    for (final item in itemRows) {
      final setRows =
          await (_db.select(_db.workoutSets)
                ..where((t) => t.workoutItemId.equals(item.id))
                ..orderBy([(t) => OrderingTerm.asc(t.setIndex)]))
              .get();
      items.add(mapWorkoutItem(item, sets: setRows.map(mapSet).toList()));
    }
    return mapWorkout(row, items: items);
  }

  Future<void> _touch(String workoutId) async {
    await (_db.update(_db.workouts)..where((t) => t.id.equals(workoutId))).write(
      WorkoutsCompanion(updatedAt: Value(DateTime.now())),
    );
  }
}
