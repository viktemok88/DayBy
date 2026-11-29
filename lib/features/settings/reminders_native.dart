import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminders.dart';

Reminders createReminders() => _NativeReminders();

class _NativeReminders implements Reminders {
  static const _id = 204;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  @override
  Future<ReminderResult> configure(
    int? minutes, {
    required String title,
    required String body,
    bool requestPermission = false,
  }) async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return ReminderResult.unavailable;
    }
    try {
      if (!_initialized) {
        final initialized = await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('ic_dayby_notification'),
          ),
        );
        if (initialized != true) return ReminderResult.failed;
        tz_data.initializeTimeZones();
        _initialized = true;
      }
      if (minutes == null) {
        await _plugin.cancel(id: _id);
        return ReminderResult.scheduled;
      }

      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()!;
      if (requestPermission) {
        if (await android.requestNotificationsPermission() != true) {
          return ReminderResult.unavailable;
        }
      } else if (await android.areNotificationsEnabled() == false) {
        return ReminderResult.unavailable;
      }

      final location = tz.getLocation(
        (await FlutterTimezone.getLocalTimezone()).identifier,
      );
      final now = tz.TZDateTime.now(location);
      final hour = minutes ~/ 60;
      final minute = minutes % 60;
      var next = tz.TZDateTime(
        location,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (!next.isAfter(now)) {
        next = tz.TZDateTime(
          location,
          now.year,
          now.month,
          now.day + 1,
          hour,
          minute,
        );
      }
      await _plugin.zonedSchedule(
        id: _id,
        title: title,
        body: body,
        scheduledDate: next,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('dayby_daily', 'DayBy'),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return ReminderResult.scheduled;
    } catch (_) {
      return ReminderResult.failed;
    }
  }

  @override
  void dispose() {}
}
