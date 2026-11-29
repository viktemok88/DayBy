import 'package:dayby/core/storage/local_values.dart';
import 'package:dayby/features/settings/reminders.dart';

class MemoryValues implements LocalValues {
  final records = <String, String>{};
  bool failWrites = false;

  @override
  Future<String?> read(String key) async => records[key];

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('Write failed');
    records[key] = value;
  }
}

class TestReminders implements Reminders {
  @override
  Future<ReminderResult> configure(
    int? minutes, {
    required String title,
    required String body,
    bool requestPermission = false,
  }) async => ReminderResult.scheduled;

  @override
  void dispose() {}
}
