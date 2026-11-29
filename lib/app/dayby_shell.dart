import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../features/auth/auth_service.dart';
import '../features/auth/profile_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/habits/habits_screen.dart';
import '../features/home/home_screen.dart';
import '../features/planner/planner_view_model.dart';
import '../features/planner/ui/planner_screen.dart';
import '../features/settings/reminders.dart';
import '../features/settings/settings_model.dart';
import '../features/settings/settings_screen.dart';
import '../features/statistics/statistics_screen.dart';
import 'presentation.dart';

enum _Destination {
  home,
  planner,
  calendar,
  habits,
  profile,
  statistics,
  settings,
}

class DayByShell extends StatefulWidget {
  const DayByShell({
    super.key,
    required this.planner,
    required this.settings,
    required this.auth,
    required this.reminders,
  });
  final PlannerViewModel planner;
  final SettingsModel settings;
  final AuthService auth;
  final Reminders reminders;

  @override
  State<DayByShell> createState() => _DayByShellState();
}

class _DayByShellState extends State<DayByShell> {
  static const _tabs = [
    _Destination.home,
    _Destination.planner,
    _Destination.calendar,
    _Destination.habits,
    _Destination.profile,
  ];

  _Destination _selected = _Destination.home;
  Timer? _dayChange;

  @override
  void initState() {
    super.initState();
    _updateAtMidnight();
  }

  void _updateAtMidnight() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _dayChange = Timer(tomorrow.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _updateAtMidnight();
    });
  }

  void _select(_Destination destination) =>
      setState(() => _selected = destination);

  @override
  void dispose() {
    _dayChange?.cancel();
    super.dispose();
  }

  Widget _screen(BuildContext context) {
    final planner = widget.planner;
    final strings = context.l10n;
    if (_selected != _Destination.settings &&
        _selected != _Destination.profile) {
      if (planner.loading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (planner.loadFailed) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Panel(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.loadFailed),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: planner.reload,
                    child: Text(strings.retry),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }
    return switch (_selected) {
      _Destination.home => HomeScreen(
        planner: planner,
        onPlanner: () => _select(_Destination.planner),
        onStatistics: () => _select(_Destination.statistics),
      ),
      _Destination.planner => PlannerScreen(planner: planner),
      _Destination.calendar => CalendarScreen(planner: planner),
      _Destination.habits => HabitsScreen(planner: planner),
      _Destination.profile => ProfileScreen(
        auth: widget.auth,
        onSettings: () => _select(_Destination.settings),
      ),
      _Destination.statistics => StatisticsScreen(planner: planner),
      _Destination.settings => SettingsScreen(
        settings: widget.settings,
        reminders: widget.reminders,
        onSignOut: widget.auth.user == null
            ? null
            : () async {
                try {
                  await widget.auth.signOut();
                  if (mounted) _select(_Destination.profile);
                } catch (_) {
                  if (context.mounted) showFailure(context, strings.authFailed);
                }
              },
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final selectedTab = switch (_selected) {
      _Destination.statistics => _Destination.home,
      _Destination.settings => _Destination.profile,
      _ => _selected,
    };
    final subpage =
        _selected == _Destination.statistics ||
        _selected == _Destination.settings;
    return PopScope(
      canPop: !subpage,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && subpage) _select(selectedTab);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: subpage
              ? BackButton(onPressed: () => _select(selectedTab))
              : null,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Icon(
                    Icons.spa_rounded,
                    size: 22,
                    color: colors.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              const Text(
                'DayBy',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          actions: [
            if (_selected != _Destination.settings)
              IconButton(
                onPressed: () => _select(_Destination.settings),
                tooltip: strings.openSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: Listenable.merge([widget.planner, widget.auth]),
            builder: (context, _) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: KeyedSubtree(
                key: ValueKey(_selected),
                child: _screen(context),
              ),
            ),
          ),
        ),
        bottomNavigationBar: Material(
          color: colors.surfaceContainer,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 830),
              child: NavigationBar(
                selectedIndex: _tabs.indexOf(selectedTab),
                onDestinationSelected: (index) => _select(_tabs[index]),
                labelBehavior:
                    NavigationDestinationLabelBehavior.onlyShowSelected,
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home_rounded),
                    label: strings.home,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.checklist_outlined),
                    selectedIcon: const Icon(Icons.checklist_rounded),
                    label: strings.planner,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.calendar_month_outlined),
                    selectedIcon: const Icon(Icons.calendar_month_rounded),
                    label: strings.calendar,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.repeat_outlined),
                    selectedIcon: const Icon(Icons.repeat_rounded),
                    label: strings.habits,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.person_outline_rounded),
                    selectedIcon: const Icon(Icons.person_rounded),
                    label: strings.profile,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
