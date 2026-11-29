import 'package:material_ui/material_ui.dart';

import '../../app/presentation.dart';
import '../planner/planner_view_model.dart';
import '../planner/ui/planner_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.planner});
  final PlannerViewModel planner;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _selected = widget.planner.today;
  late DateTime _month = DateTime(_selected.year, _selected.month);

  void _moveMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selected = _month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final dates = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final first = dates.firstDayOfWeekIndex;
    final offset = (_month.weekday % 7 - first + 7) % 7;
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final weeks = (offset + days + 6) ~/ 7;
    final tasks = widget.planner.tasksOn(_selected);
    final datesWithTasks = widget.planner.tasks.map((task) => task.due).toSet();

    return ScreenFrame(
      title: strings.calendar,
      children: [
        Panel(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: strings.previousMonth,
                    onPressed: () => _moveMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      dates.formatMonthYear(_month),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: strings.nextMonth,
                    onPressed: () => _moveMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Text(
                        dates.narrowWeekdays[(i + first) % 7],
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ),
                ],
              ),
              for (var row = 0; row < weeks; row++)
                Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: _dayCell(
                          row * 7 + col - offset + 1,
                          days,
                          datesWithTasks,
                          dates,
                          colors,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          dates.formatFullDate(_selected),
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        if (tasks.isEmpty)
          EmptyPanel(icon: Icons.event_outlined, text: strings.noTasksOnDate)
        else
          Panel(
            child: Column(
              children: [
                for (final task in tasks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: PlannerTaskTile(task: task),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _dayCell(
    int number,
    int last,
    Set<DateTime?> marked,
    MaterialLocalizations dates,
    ColorScheme colors,
  ) {
    if (number < 1 || number > last) return const SizedBox(height: 44);
    final day = DateTime(_month.year, _month.month, number);
    final selected = day == _selected;
    return Tooltip(
      message: dates.formatFullDate(day),
      child: Semantics(
        selected: selected,
        child: TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 43),
            padding: EdgeInsets.zero,
            backgroundColor: selected ? colors.primaryContainer : null,
            foregroundColor: selected
                ? colors.onPrimaryContainer
                : colors.onSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => setState(() => _selected = day),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(dates.formatDecimal(number)),
              if (marked.contains(day))
                Icon(Icons.circle, size: 5, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
