import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/storage/local_values.dart';

class SettingsModel extends ChangeNotifier {
  SettingsModel(this._values) {
    unawaited(reload());
  }

  static const _key = 'dayby.settings.v1';
  final LocalValues _values;
  bool _dark = true;
  String _language = 'ru';
  int? _reminderMinutes;
  bool _busy = true;
  bool _readFailed = false;
  bool _disposed = false;

  bool get dark => _dark;
  String get language => _language;
  int? get reminderMinutes => _reminderMinutes;
  bool get busy => _busy;
  bool get readFailed => _readFailed;

  Future<void> reload() async {
    _busy = true;
    _publish();
    try {
      final value = await _values.read(_key);
      if (value != null) {
        final json = jsonDecode(value) as Map<String, Object?>;
        final language = json['language'] as String? ?? 'ru';
        final reminder = json['reminderMinutes'] as int?;
        _dark = json['dark'] as bool? ?? true;
        _language = const ['ru', 'ky', 'en'].contains(language)
            ? language
            : 'ru';
        _reminderMinutes = reminder != null && reminder >= 0 && reminder < 1440
            ? reminder
            : null;
      }
      _readFailed = false;
    } catch (_) {
      _readFailed = true;
    } finally {
      _busy = false;
      _publish();
    }
  }

  Future<bool> setDark(bool value) => _save(value, _language, _reminderMinutes);
  Future<bool> setLanguage(String value) =>
      _save(_dark, value, _reminderMinutes);
  Future<bool> setReminder(int? value) => _save(_dark, _language, value);

  Future<bool> _save(bool dark, String language, int? reminder) async {
    if (_busy || _readFailed || _disposed) return false;
    _busy = true;
    _publish();
    try {
      await _values.write(
        _key,
        jsonEncode({
          'dark': dark,
          'language': language,
          'reminderMinutes': reminder,
        }),
      );
      _dark = dark;
      _language = language;
      _reminderMinutes = reminder;
      return true;
    } catch (_) {
      return false;
    } finally {
      _busy = false;
      _publish();
    }
  }

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
