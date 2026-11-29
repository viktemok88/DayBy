import 'package:material_ui/material_ui.dart';

import '../../app/presentation.dart';
import '../planner/planner_view_model.dart';
import '../planner/ui/planner_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.planner,
    required this.onPlanner,
    required this.onStatistics,
  });

  final PlannerViewModel planner;
  final VoidCallback onPlanner;
  final VoidCallback onStatistics;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final today = planner.today;
    final dueToday = planner.tasksOn(today).toList();
    final progress = planner.progress;
    return ScreenFrame(
      title: strings.home,
      action: OutlinedButton.icon(
        onPressed: onStatistics,
        icon: const Icon(Icons.insights_outlined),
        label: Text(strings.statistics),
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: colors.outlineVariant),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.primaryContainer, colors.surfaceContainer],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final intro = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    MaterialLocalizations.of(context).formatFullDate(today),
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 9),
                  Text(strings.today, style: theme.headlineLarge),
                  const SizedBox(height: 5),
                  Text(
                    strings.taskCount(dueToday.length),
                    style: theme.titleMedium,
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onPlanner,
                    icon: const Icon(Icons.checklist_rounded),
                    label: Text(strings.planner),
                  ),
                ],
              );
              final summary = Panel(
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 72,
                      child: Stack(
                        alignment: Alignment.center,
                        fit: StackFit.expand,
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(end: progress.fraction),
                            duration: const Duration(milliseconds: 300),
                            builder: (_, value, _) => CircularProgressIndicator(
                              value: value,
                              color: colors.primary,
                              backgroundColor: colors.surfaceContainerHighest,
                              strokeWidth: 6,
                              strokeCap: StrokeCap.round,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                          Center(
                            child: Text(
                              '${progress.percent}%',
                              style: theme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(strings.progress, style: theme.titleMedium),
                          Text(
                            strings.doneOf(progress.completed, progress.total),
                            style: TextStyle(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
              return constraints.maxWidth >= 650
                  ? Row(
                      children: [
                        Expanded(child: intro),
                        const SizedBox(width: 22),
                        SizedBox(width: 315, child: summary),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [intro, const SizedBox(height: 18), summary],
                    );
            },
          ),
        ),
        const SizedBox(height: 24),
        Text(strings.todayTasks, style: theme.titleLarge),
        const SizedBox(height: 12),
        if (dueToday.isEmpty)
          EmptyPanel(
            icon: Icons.event_available_outlined,
            text: strings.noTodayTasks,
          )
        else
          Panel(
            child: Column(
              children: [
                for (final list in planner.lists)
                  for (final task in list.tasks.where(
                    (task) => task.due == today,
                  ))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: PlannerTaskTile(
                        task: task,
                        onComplete: (done) async {
                          final saved = await planner.setTaskCompleted(
                            list.id,
                            task.id,
                            done,
                          );
                          if (!saved && context.mounted) showFailure(context);
                        },
                      ),
                    ),
              ],
            ),
          ),
      ],
    );
  }
}
