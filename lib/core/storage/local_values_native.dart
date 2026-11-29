import 'package:shared_preferences/shared_preferences.dart';

import 'local_values.dart';

LocalValues createLocalValues() => _NativeLocalValues();

class _NativeLocalValues implements LocalValues {
  final _preferences = SharedPreferencesAsync();

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);
}
