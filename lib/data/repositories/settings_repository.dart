import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../models/records.dart';
import '../remote/sync_boundary.dart';
import 'mappers.dart';

class SettingsRepository {
  SettingsRepository(this._db, {RemoteSyncGateway? sync})
    : _sync = sync ?? const DisabledRemoteSyncGateway();

  final AppDatabase _db;
  final RemoteSyncGateway _sync;

  Future<AppSettings> get() async {
    final row = await (_db.select(
      _db.appSettingsRows,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    if (row != null) return mapSettings(row);
    await _db
        .into(_db.appSettingsRows)
        .insert(AppSettingsRowsCompanion.insert(id: const Value(1)));
    return const AppSettings();
  }

  Future<AppSettings> save(AppSettings settings) async {
    await (_db.update(_db.appSettingsRows)..where((t) => t.id.equals(1))).write(
      AppSettingsRowsCompanion(
        defaultWeightKg: Value(settings.defaultWeightKg),
        weightUnit: Value(settings.weightUnit),
        lengthUnit: Value(settings.lengthUnit),
        dailyKcalTarget: Value(settings.dailyKcalTarget),
        breakfastLabel: Value(settings.breakfastLabel),
        lunchLabel: Value(settings.lunchLabel),
        dinnerLabel: Value(settings.dinnerLabel),
        snackLabel: Value(settings.snackLabel),
        healthSyncEnabled: const Value(false),
        hasCompletedOnboarding: Value(settings.hasCompletedOnboarding),
      ),
    );
    await _sync.pushLocalChanges();
    return get();
  }
}
