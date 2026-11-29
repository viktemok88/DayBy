import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/storage/local_values.dart';
import '../features/auth/auth_service.dart';
import '../features/planner/data/planner_repository.dart';
import '../features/planner/planner_view_model.dart';
import '../features/settings/reminders.dart';
import '../features/settings/settings_model.dart';
import '../l10n/generated/app_localizations.dart';
import 'dayby_shell.dart';
import 'dayby_theme.dart';

class DayByApp extends StatefulWidget {
  const DayByApp({super.key, required this.values, required this.reminders});
  final LocalValues values;
  final Reminders reminders;

  @override
  State<DayByApp> createState() => _DayByAppState();
}

class _DayByAppState extends State<DayByApp> {
  late final _settings = SettingsModel(widget.values);
  late final _planner = PlannerViewModel(LocalPlannerRepository(widget.values));
  final _auth = AuthService();
  bool _restoredReminder = false;

  @override
  void initState() {
    super.initState();
    _settings.addListener(_restoreReminder);
    _restoreReminder();
  }

  void _restoreReminder() {
    if (_restoredReminder || _settings.busy || _settings.readFailed) return;
    _restoredReminder = true;
    final minutes = _settings.reminderMinutes;
    if (minutes == null) return;
    final strings = lookupAppLocalizations(Locale(_settings.language));
    unawaited(
      widget.reminders.configure(
        minutes,
        title: strings.dailyReminder,
        body: strings.dailyReminderBody,
      ),
    );
  }

  @override
  void dispose() {
    _settings.removeListener(_restoreReminder);
    _settings.dispose();
    _planner.dispose();
    _auth.dispose();
    widget.reminders.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _settings,
    builder: (context, _) => MaterialApp(
      title: 'DayBy',
      debugShowCheckedModeBanner: false,
      locale: Locale(_settings.language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: dayByTheme(Brightness.light),
      darkTheme: dayByTheme(Brightness.dark),
      themeMode: _settings.dark ? ThemeMode.dark : ThemeMode.light,
      home: DayByShell(
        planner: _planner,
        settings: _settings,
        auth: _auth,
        reminders: widget.reminders,
      ),
    ),
  );
}
