import 'package:material_ui/material_ui.dart';

import '../data/db/app_database.dart';
import '../data/models/records.dart';
import '../data/remote/sync_boundary.dart';
import '../data/repositories/body_repository.dart';
import '../data/repositories/exercise_repository.dart';
import '../data/repositories/food_repository.dart';
import '../data/repositories/meal_repository.dart';
import '../data/repositories/reminder_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/today_repository.dart';
import '../data/repositories/workout_repository.dart';
import '../health/health_reader.dart';
import '../notifications/notification_service.dart';

class AppState extends ChangeNotifier {
  AppState({
    required this.db,
    required this.exercises,
    required this.workouts,
    required this.foods,
    required this.meals,
    required this.body,
    required this.reminders,
    required this.settings,
    required this.today,
    required this.notifications,
    required this.health,
    this.enableNotifications = true,
  });

  final AppDatabase db;
  final ExerciseRepository exercises;
  final WorkoutRepository workouts;
  final FoodRepository foods;
  final MealRepository meals;
  final BodyRepository body;
  final ReminderRepository reminders;
  final SettingsRepository settings;
  final TodayRepository today;
  final NotificationService notifications;
  final HealthReader health;
  final bool enableNotifications;

  AppSettings currentSettings = const AppSettings();
  int generation = 0;
  int tabIndex = 0;

  static Future<AppState> bootstrap({
    AppDatabase? database,
    bool enableNotifications = true,
  }) async {
    const sync = DisabledRemoteSyncGateway();
    final db = database ?? AppDatabase.defaults();
    await db.seedIfNeeded();
    final exercises = ExerciseRepository(db, sync: sync);
    final foods = FoodRepository(db, sync: sync);
    final state = AppState(
      db: db,
      exercises: exercises,
      workouts: WorkoutRepository(db, exercises: exercises, sync: sync),
      foods: foods,
      meals: MealRepository(db, foods: foods, sync: sync),
      body: BodyRepository(db, sync: sync),
      reminders: ReminderRepository(db, sync: sync),
      settings: SettingsRepository(db, sync: sync),
      today: TodayRepository(
        meals: MealRepository(db, foods: foods, sync: sync),
        workouts: WorkoutRepository(db, exercises: exercises, sync: sync),
        body: BodyRepository(db, sync: sync),
        settings: SettingsRepository(db, sync: sync),
      ),
      notifications: NotificationService(),
      health: const UnavailableHealthReader(),
      enableNotifications: enableNotifications,
    );
    await state.reloadSettings();
    if (enableNotifications) {
      try {
        await state.notifications.init();
        await state.resyncReminders();
      } catch (_) {
        // Tests and desktop sessions may not have a notification plugin.
      }
    }
    return state;
  }

  Future<void> reloadSettings() async {
    currentSettings = await settings.get();
    notifyListeners();
  }

  void bump() {
    generation++;
    notifyListeners();
  }

  void setTab(int index) {
    tabIndex = index;
    notifyListeners();
  }

  Future<void> saveSettings(AppSettings next) async {
    currentSettings = await settings.save(next);
    bump();
  }

  Future<double?> estimateWeight() {
    return body.weightForEstimate(
      defaultWeightKg: currentSettings.defaultWeightKg,
    );
  }

  Future<void> resyncReminders() async {
    if (!enableNotifications) return;
    final items = await reminders.list();
    await notifications.syncReminders(items);
  }
}
