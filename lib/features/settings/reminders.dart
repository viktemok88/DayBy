enum ReminderResult { scheduled, unavailable, failed }

abstract interface class Reminders {
  Future<ReminderResult> configure(
    int? minutes, {
    required String title,
    required String body,
    bool requestPermission = false,
  });

  void dispose();
}
