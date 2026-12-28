import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../models/enums.dart';
import '../models/records.dart';
import '../remote/sync_boundary.dart';
import 'mappers.dart';

class BodyRepository {
  BodyRepository(this._db, {RemoteSyncGateway? sync})
    : _sync = sync ?? const DisabledRemoteSyncGateway();

  final AppDatabase _db;
  final RemoteSyncGateway _sync;
  final _uuid = const Uuid();

  Future<BodyMetric> add({
    required BodyMetricType type,
    required double value,
    DateTime? measuredAt,
    String? note,
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    await _db
        .into(_db.bodyMetrics)
        .insert(
          BodyMetricsCompanion.insert(
            id: id,
            type: type.name,
            value: value,
            unit: type.unit,
            measuredAt: measuredAt ?? now,
            source: HealthSource.manual.name,
            note: Value(note),
            createdAt: now,
          ),
        );
    await _sync.pushLocalChanges();
    return (await getById(id))!;
  }

  Future<BodyMetric?> getById(String id) async {
    final row = await (_db.select(
      _db.bodyMetrics,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : mapBodyMetric(row);
  }

  Future<List<BodyMetric>> list({
    BodyMetricType? type,
    DateTime? from,
    DateTime? to,
  }) async {
    final query = _db.select(_db.bodyMetrics)
      ..orderBy([(t) => OrderingTerm.desc(t.measuredAt)]);
    if (type != null) {
      query.where((t) => t.type.equals(type.name));
    }
    if (from != null) {
      query.where((t) => t.measuredAt.isBiggerOrEqualValue(from));
    }
    if (to != null) {
      query.where((t) => t.measuredAt.isSmallerThanValue(to));
    }
    return (await query.get()).map(mapBodyMetric).toList();
  }

  Future<BodyMetric?> latest(BodyMetricType type) async {
    final row =
        await (_db.select(_db.bodyMetrics)
              ..where((t) => t.type.equals(type.name))
              ..orderBy([(t) => OrderingTerm.desc(t.measuredAt)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : mapBodyMetric(row);
  }

  Future<BodyMetric?> latestOnDay(BodyMetricType type, DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final row =
        await (_db.select(_db.bodyMetrics)
              ..where(
                (t) =>
                    t.type.equals(type.name) &
                    t.measuredAt.isBiggerOrEqualValue(start) &
                    t.measuredAt.isSmallerThanValue(end),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.measuredAt)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : mapBodyMetric(row);
  }

  Future<void> delete(String id) async {
    await (_db.delete(_db.bodyMetrics)..where((t) => t.id.equals(id))).go();
    await _sync.pushLocalChanges();
  }

  Future<double?> weightForEstimate({double? defaultWeightKg}) async {
    final latestWeight = await latest(BodyMetricType.weight);
    return latestWeight?.value ?? defaultWeightKg;
  }
}
