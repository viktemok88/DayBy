import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/presentation.dart';
import '../../l10n/generated/app_localizations.dart';
import 'reminders.dart';
import 'settings_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.reminders,
    this.onSignOut,
  });

  final SettingsModel settings;
  final Reminders reminders;
  final VoidCallback? onSignOut;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _changingReminder = false;

  Future<void> _changeReminder(
    int? minutes, {
    bool requestPermission = false,
  }) async {
    if (_changingReminder) return;
    final strings = context.l10n;
    final previous = widget.settings.reminderMinutes;
    setState(() => _changingReminder = true);
    try {
      final result = await widget.reminders.configure(
        minutes,
        title: strings.dailyReminder,
        body: strings.dailyReminderBody,
        requestPermission: requestPermission,
      );
      if (result != ReminderResult.scheduled) {
        if (mounted) {
          showFailure(
            context,
            result == ReminderResult.unavailable
                ? strings.reminderUnavailable
                : strings.reminderError,
          );
        }
        return;
      }
      if (!await widget.settings.setReminder(minutes)) {
        await widget.reminders.configure(
          previous,
          title: strings.dailyReminder,
          body: strings.dailyReminderBody,
        );
        if (mounted) showFailure(context);
      }
    } finally {
      if (mounted) setState(() => _changingReminder = false);
    }
  }

  Future<void> _chooseTime(int minutes) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (selected != null && mounted) {
      await _changeReminder(selected.hour * 60 + selected.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final settings = widget.settings;
    final minutes = settings.reminderMinutes;
    final disabled = settings.busy || _changingReminder || settings.readFailed;
    return ScreenFrame(
      title: strings.settings,
      children: [
        if (settings.readFailed) ...[
          Panel(
            child: ListTile(
              title: Text(strings.loadFailed),
              trailing: TextButton(
                onPressed: settings.busy ? null : settings.reload,
                child: Text(strings.retry),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.theme,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.dark_mode_outlined),
                      label: Text(strings.dark),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.light_mode_outlined),
                      label: Text(strings.light),
                    ),
                  ],
                  selected: {settings.dark},
                  onSelectionChanged: disabled
                      ? null
                      : (value) async {
                          final saved = await settings.setDark(value.single);
                          if (!saved && context.mounted) showFailure(context);
                        },
                ),
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue: settings.language,
                isExpanded: true,
                decoration: InputDecoration(labelText: strings.language),
                items: const [
                  DropdownMenuItem(value: 'ru', child: Text('Русский')),
                  DropdownMenuItem(value: 'ky', child: Text('Кыргызча')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: disabled
                    ? null
                    : (value) async {
                        if (value == null || value == settings.language) return;
                        if (!await settings.setLanguage(value)) {
                          if (context.mounted) showFailure(context);
                          return;
                        }
                        if (minutes != null) {
                          final translated = lookupAppLocalizations(
                            Locale(value),
                          );
                          final result = await widget.reminders.configure(
                            minutes,
                            title: translated.dailyReminder,
                            body: translated.dailyReminderBody,
                          );
                          if (result == ReminderResult.failed &&
                              context.mounted) {
                            showFailure(context);
                          }
                        }
                      },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.notifications,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.dailyReminder),
                subtitle: Text(
                  kIsWeb ? strings.reminderWeb : strings.reminderAndroid,
                ),
                value: minutes != null,
                onChanged: disabled
                    ? null
                    : (enabled) => _changeReminder(
                        enabled ? 19 * 60 : null,
                        requestPermission: enabled,
                      ),
              ),
              if (minutes != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: disabled ? null : () => _chooseTime(minutes),
                    icon: const Icon(Icons.schedule_rounded),
                    label: Text(
                      '${strings.reminderTime} · '
                      '${TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context)}',
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.onSignOut case final VoidCallback signOut) ...[
          const SizedBox(height: 14),
          Panel(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.logout_rounded),
              title: Text(strings.signOut),
              onTap: signOut,
            ),
          ),
        ],
      ],
    );
  }
}
