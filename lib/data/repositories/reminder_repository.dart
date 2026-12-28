import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../models/enums.dart';
import '../models/records.dart';
import '../remote/sync_boundary.dart';
import 'mappers.dart';

class ReminderRepository {
  ReminderRepository(this._db, {RemoteSyncGateway? sync})
    : _sync = sync ?? const DisabledRemoteSyncGateway();

  final AppDatabase _db;
  final RemoteSyncGateway _sync;
  final _uuid = const Uuid();

  Future<List<Reminder>> list() async {
    final rows =
        await (_db.select(_db.reminders)..orderBy([
              (t) => OrderingTerm.asc(t.timeLocal),
              (t) => OrderingTerm.asc(t.title),
            ]))
            .get();
    return rows.map(mapReminder).toList();
  }

  Future<Reminder?> getById(String id) async {
    final row = await (_db.select(
      _db.reminders,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : mapReminder(row);
  }

  Future<Reminder> save({
    String? id,
    required ReminderType type,
    MealType? mealType,
    required String title,
    required String body,
    required String timeLocal,
    required RepeatRule repeatRule,
    List<int> weekdays = const [],
    bool enabled = true,
  }) async {
    final now = DateTime.now();
    final reminderId = id ?? _uuid.v4();
    final weekdayText = weekdays.isEmpty ? null : weekdays.join(',');
    if (id == null) {
      await _db
          .into(_db.reminders)
          .insert(
            RemindersCompanion.insert(
              id: reminderId,
              type: type.name,
              mealType: Value(mealType?.name),
              title: title,
              body: body,
              timeLocal: timeLocal,
              repeatRule: repeatRule.name,
              weekdays: Value(weekdayText),
              enabled: Value(enabled),
              createdAt: now,
              updatedAt: now,
            ),
          );
    } else {
      await (_db.update(_db.reminders)..where((t) => t.id.equals(reminderId)))
          .write(
            RemindersCompanion(
              type: Value(type.name),
              mealType: Value(mealType?.name),
              title: Value(title),
              body: Value(body),
              timeLocal: Value(timeLocal),
              repeatRule: Value(repeatRule.name),
              weekdays: Value(weekdayText),
              enabled: Value(enabled),
              updatedAt: Value(now),
            ),
          );
    }
    await _sync.pushLocalChanges();
    return (await getById(reminderId))!;
  }

  Future<void> setEnabled(String id, bool enabled) async {
    await (_db.update(_db.reminders)..where((t) => t.id.equals(id))).write(
      RemindersCompanion(
        enabled: Value(enabled),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _sync.pushLocalChanges();
  }

  Future<void> delete(String id) async {
    await (_db.delete(_db.reminders)..where((t) => t.id.equals(id))).go();
    await _sync.pushLocalChanges();
  }
}
