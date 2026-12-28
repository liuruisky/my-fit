import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/enums.dart';
import '../data/models/records.dart';

class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _channelId = 'myfit_reminders';
  static const _timerChannelId = 'myfit_timer';

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linux = LinuxInitializationSettings(defaultActionName: '打开');
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: android,
        iOS: darwin,
        linux: linux,
      ),
    );
    _ready = true;
  }

  Future<bool> hasPermission() async {
    if (kIsWeb) return false;
    if (Platform.isAndroid) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.areNotificationsEnabled() ??
          false;
    }
    if (Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();
      final status = await ios?.checkPermissions();
      return status?.isEnabled ?? false;
    }
    return true;
  }

  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
      final granted = await android?.requestNotificationsPermission() ?? false;
      await android?.requestExactAlarmsPermission();
      return granted;
    }
    if (Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  Future<void> syncReminders(List<Reminder> reminders) async {
    try {
      await init();
      await _plugin.cancelAll();
      for (final reminder in reminders.where((item) => item.enabled)) {
        await scheduleReminder(reminder);
      }
    } catch (_) {
      // Saving the reminder locally must succeed even if this platform
      // cannot schedule notifications, such as the Linux desktop plugin.
    }
  }

  Future<void> scheduleReminder(Reminder reminder) async {
    try {
      await _scheduleReminder(reminder);
    } catch (_) {}
  }

  Future<void> _scheduleReminder(Reminder reminder) async {
    await init();
    final parts = reminder.timeLocal.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        '提醒',
        channelDescription: '锻炼、记餐和称重提醒',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
      linux: const LinuxNotificationDetails(),
    );

    if (reminder.repeatRule == RepeatRule.weekly) {
      final days = reminder.weekdays.isEmpty
          ? [DateTime.now().weekday]
          : reminder.weekdays;
      for (final weekday in days) {
        await _plugin.zonedSchedule(
          id: _notificationId(reminder.id, weekday),
          title: reminder.title,
          body: reminder.body,
          scheduledDate: _nextWeekday(weekday, hour, minute),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: reminder.id,
        );
      }
      return;
    }

    final scheduled = reminder.repeatRule == RepeatRule.once
        ? _nextOnce(hour, minute)
        : _nextDaily(hour, minute);
    await _plugin.zonedSchedule(
      id: _notificationId(reminder.id, 0),
      title: reminder.title,
      body: reminder.body,
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: reminder.repeatRule == RepeatRule.daily
          ? DateTimeComponents.time
          : null,
      payload: reminder.id,
    );
  }

  Future<void> cancelReminder(Reminder reminder) async {
    for (var i = 0; i <= 7; i++) {
      await _plugin.cancel(id: _notificationId(reminder.id, i));
    }
  }

  Future<void> showTimerFinished(String title) async {
    try {
      await init();
      await _plugin.show(
        id: 900001,
        title: '计时结束',
        body: title,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _timerChannelId,
            '计时',
            channelDescription: '倒计时结束提醒',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          linux: LinuxNotificationDetails(),
        ),
      );
    } catch (_) {}
  }

  tz.TZDateTime _nextDaily(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) {
      next = next.add(const Duration(days: 1));
    }
    return next;
  }

  tz.TZDateTime _nextOnce(int hour, int minute) => _nextDaily(hour, minute);

  tz.TZDateTime _nextWeekday(int weekday, int hour, int minute) {
    var next = _nextDaily(hour, minute);
    while (next.weekday != weekday) {
      next = next.add(const Duration(days: 1));
    }
    return next;
  }

  int _notificationId(String reminderId, int salt) {
    return reminderId.hashCode.abs() % 100000 + salt * 100000;
  }
}

String defaultReminderTitle(ReminderType type, {MealType? mealType}) {
  return switch (type) {
    ReminderType.workout => '该锻炼了',
    ReminderType.meal => '该记${mealType?.defaultLabel ?? '餐'}了',
    ReminderType.weigh => '该称重了',
    ReminderType.custom => 'myfit 提醒',
  };
}
