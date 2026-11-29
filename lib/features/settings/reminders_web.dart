import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'reminders.dart';

Reminders createReminders() => _WebReminders();

class _WebReminders implements Reminders {
  Timer? _timer;
  bool _disposed = false;
  int _revision = 0;

  @override
  Future<ReminderResult> configure(
    int? minutes, {
    required String title,
    required String body,
    bool requestPermission = false,
  }) async {
    final revision = ++_revision;
    if (minutes == null) {
      _timer?.cancel();
      return ReminderResult.scheduled;
    }
    try {
      if (!web.window.hasProperty('Notification'.toJS).toDart) {
        return ReminderResult.unavailable;
      }
      var permission = web.Notification.permission;
      if (permission == 'default' && requestPermission) {
        permission = (await web.Notification.requestPermission().toDart).toDart;
      }
      if (_disposed || permission != 'granted') {
        return ReminderResult.unavailable;
      }
      final registration = await web.window.navigator.serviceWorker
          .register(
            'dayby_notifications.js'.toJS,
            web.RegistrationOptions(scope: 'dayby-reminders/'),
          )
          .toDart;
      if (_disposed || revision != _revision) return ReminderResult.unavailable;

      _timer?.cancel();
      _schedule(minutes, title, body, registration);
      return ReminderResult.scheduled;
    } catch (_) {
      return ReminderResult.failed;
    }
  }

  void _schedule(
    int minutes,
    String title,
    String body,
    web.ServiceWorkerRegistration registration,
  ) {
    final now = DateTime.now();
    var next = DateTime(
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (!next.isAfter(now)) {
      next = DateTime(
        now.year,
        now.month,
        now.day + 1,
        minutes ~/ 60,
        minutes % 60,
      );
    }
    _timer = Timer(next.difference(now), () async {
      if (_disposed || web.Notification.permission != 'granted') return;
      _schedule(minutes, title, body, registration);
      try {
        await registration
            .showNotification(
              title,
              web.NotificationOptions(body: body, tag: 'dayby_daily'),
            )
            .toDart;
      } catch (_) {
        // Browser policy can change while DayBy is open.
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}
