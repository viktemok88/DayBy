import 'package:web/web.dart' as web;

import 'local_values.dart';

LocalValues createLocalValues() => _BrowserLocalValues();

class _BrowserLocalValues implements LocalValues {
  @override
  Future<String?> read(String key) async =>
      web.window.localStorage.getItem(key);

  @override
  Future<void> write(String key, String value) async {
    web.window.localStorage.setItem(key, value);
  }
}
