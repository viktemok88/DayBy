import 'package:material_ui/material_ui.dart';

import '../../app/presentation.dart';
import '../../core/local_day.dart';
import '../planner/planner_view_model.dart';
import '../planner/ui/title_dialog.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key, required this.planner});
  final PlannerViewModel planner;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final dates = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = planner.today;
    return ScreenFrame(
      title: strings.habits,
      action: FilledButton.icon(
        onPressed: () => showTitleDialog(
          context,
          title: strings.newHabit,
          fieldLabel: strings.habitName,
          submitLabel: strings.create,
          maxLength: 80,
          onSubmit: planner.addHabit,
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.newHabit),
      ),
      children: [
        if (planner.habits.isEmpty)
          EmptyPanel(
            icon: Icons.repeat_rounded,
            text: strings.noHabits,
            hint: strings.noHabitsHint,
          )
        else
          ResponsiveCards(
            children: [
              for (final habit in planner.habits)
                Panel(
                  key: ValueKey(habit.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              habit.title,
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: strings.deleteHabit,
                            onPressed: () => confirmRemoval(
                              context,
                              strings.deleteHabit,
                              strings.deleteHabitPrompt(habit.title),
                              () => planner.deleteHabit(habit.id),
                            ),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        strings.streak(habit.streak(today)),
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          for (var i = 6; i >= 0; i--)
                            Expanded(
                              child: Tooltip(
                                message: dates.formatFullDate(
                                  addDays(today, -i),
                                ),
                                child: Icon(
                                  habit.isDone(addDays(today, -i))
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked,
                                  color: habit.isDone(addDays(today, -i))
                                      ? colors.primary
                                      : colors.outline,
                                  size: 20,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final saved = await planner.setHabitCompleted(
                            habit.id,
                            today,
                            !habit.isDone(today),
                          );
                          if (!saved && context.mounted) showFailure(context);
                        },
                        icon: Icon(
                          habit.isDone(today)
                              ? Icons.undo_rounded
                              : Icons.check_rounded,
                        ),
                        label: Text(
                          habit.isDone(today)
                              ? strings.undoCheckIn
                              : strings.checkIn,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
