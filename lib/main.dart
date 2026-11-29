import 'package:flutter/widgets.dart';

import 'app/dayby_app.dart';
import 'core/storage/local_values_native.dart'
    if (dart.library.js_interop) 'core/storage/local_values_web.dart';
import 'features/settings/reminders_native.dart'
    if (dart.library.js_interop) 'features/settings/reminders_web.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(DayByApp(values: createLocalValues(), reminders: createReminders()));
}
