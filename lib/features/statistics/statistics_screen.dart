import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/presentation.dart';
import '../../core/local_day.dart';
import '../planner/data/planner_models.dart';
import '../planner/planner_view_model.dart';

enum _Period { week, month }

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key, required this.planner});
  final PlannerViewModel planner;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  _Period _period = _Period.week;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final dates = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = widget.planner.today;
    final week = _period == _Period.week;
    final start = week
        ? addDays(
            today,
            -((today.weekday % 7 - dates.firstDayOfWeekIndex + 7) % 7),
          )
        : DateTime(today.year, today.month);
    final end = week
        ? addDays(start, 7)
        : DateTime(today.year, today.month + 1);
    final count = week ? 7 : DateUtils.getDaysInMonth(today.year, today.month);
    final progress = TaskProgress.fromTasks(
      widget.planner.tasks.where(
        (task) => task.due != null && inPeriod(task.due!, start, end),
      ),
    );
    final completedByDay = <String, int>{};
    for (final task in widget.planner.tasks) {
      final completedOn = task.completedOn;
      if (completedOn != null && inPeriod(completedOn, start, end)) {
        completedByDay.update(
          dayKey(completedOn),
          (value) => value + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final maxBar = completedByDay.values.fold(1, math.max);

    return ScreenFrame(
      title: strings.statistics,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<_Period>(
            segments: [
              ButtonSegment(value: _Period.week, label: Text(strings.thisWeek)),
              ButtonSegment(
                value: _Period.month,
                label: Text(strings.thisMonth),
              ),
            ],
            selected: {_period},
            onSelectionChanged: (value) =>
                setState(() => _period = value.single),
          ),
        ),
        const SizedBox(height: 15),
        ResponsiveCards(
          children: [
            _Metric(
              label: strings.completedTasks,
              value: dates.formatDecimal(
                completedByDay.values.fold(0, (sum, value) => sum + value),
              ),
            ),
            _Metric(
              label: strings.productivity,
              value: '${progress.percent}%',
              detail: strings.statsHint,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(strings.weekActivity, style: theme.textTheme.titleLarge),
              const SizedBox(height: 20),
              SizedBox(
                height: 110,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < count; i++)
                      Expanded(
                        child: Tooltip(
                          message:
                              '${dates.formatFullDate(addDays(start, i))} · '
                              '${strings.taskCount(completedByDay[dayKey(addDays(start, i))] ?? 0)}',
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: week ? 4 : 1,
                            ),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(
                                end:
                                    (completedByDay[dayKey(
                                          addDays(start, i),
                                        )] ??
                                        0) /
                                    maxBar,
                              ),
                              duration: const Duration(milliseconds: 270),
                              builder: (_, value, _) => Container(
                                height: 3 + 103 * value,
                                decoration: BoxDecoration(
                                  color: value == 0
                                      ? colors.outlineVariant
                                      : colors.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: Text(
                        week
                            ? dates.narrowWeekdays[addDays(start, i).weekday %
                                  7]
                            : (i == 0 || i == count - 1
                                  ? dates.formatDecimal(i + 1)
                                  : ''),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.detail});
  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.headlineLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          if (detail case final String text)
            Text(
              text,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
