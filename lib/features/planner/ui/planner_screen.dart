import 'package:material_ui/material_ui.dart';

import '../../../app/presentation.dart';
import '../data/planner_models.dart';
import '../planner_view_model.dart';
import 'task_dialog.dart';
import 'title_dialog.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key, required this.planner});

  final PlannerViewModel planner;

  Future<void> _edit(BuildContext context, int listId, PlannerTask task) =>
      showTaskDialog(
        context,
        task: task,
        onSave: (edit) => planner.editTask(
          listId,
          task.id,
          title: edit.title,
          priority: edit.priority,
          status: edit.status,
          due: edit.due,
        ),
      );

  Future<void> _delete(
    BuildContext context,
    int listId,
    PlannerTask task,
  ) async {
    final strings = context.l10n;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(strings.deleteTask),
        content: Text(strings.deleteTaskPrompt(task.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final saved = await planner.deleteTask(listId, task.id);
    if (!saved && context.mounted) showFailure(context);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    return ScreenFrame(
      title: strings.planner,
      action: FilledButton.icon(
        onPressed: () => showTitleDialog(
          context,
          title: strings.newList,
          fieldLabel: strings.listName,
          submitLabel: strings.create,
          maxLength: 60,
          onSubmit: planner.addList,
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.createList),
      ),
      children: [
        if (planner.lists.isEmpty)
          EmptyPanel(
            icon: Icons.checklist_rounded,
            text: strings.noLists,
            hint: strings.noListsHint,
          )
        else ...[
          Text(strings.lists, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          ResponsiveCards(
            children: [
              for (final list in planner.lists)
                Panel(
                  key: ValueKey(list.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              list.title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            strings.ratio(
                              list.tasks.where((task) => task.completed).length,
                              list.tasks.length,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (list.tasks.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            strings.emptyList,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ),
                      for (final task in list.tasks)
                        Padding(
                          key: ValueKey(task.id),
                          padding: const EdgeInsets.only(bottom: 6),
                          child: PlannerTaskTile(
                            task: task,
                            onComplete: (value) async {
                              final saved = await planner.setTaskCompleted(
                                list.id,
                                task.id,
                                value,
                              );
                              if (!saved && context.mounted) {
                                showFailure(context);
                              }
                            },
                            onEdit: () => _edit(context, list.id, task),
                            onDelete: () => _delete(context, list.id, task),
                          ),
                        ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () => showTaskDialog(
                            context,
                            onSave: (edit) => planner.addTask(
                              list.id,
                              edit.title,
                              priority: edit.priority,
                              status: edit.status,
                              due: edit.due,
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(strings.addTask),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class PlannerTaskTile extends StatelessWidget {
  const PlannerTaskTile({
    super.key,
    required this.task,
    this.onComplete,
    this.onEdit,
    this.onDelete,
  });

  final PlannerTask task;
  final ValueChanged<bool>? onComplete;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = context.l10n;
    final subtitle = [
      statusLabel(context, task.status),
      if (task.priority != TaskPriority.normal)
        priorityLabel(context, task.priority),
      if (task.due case final DateTime date)
        MaterialLocalizations.of(context).formatCompactDate(date),
    ].join(' · ');
    final title = Text(
      task.title,
      style: task.completed
          ? const TextStyle(decoration: TextDecoration.lineThrough)
          : null,
    );
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(13),
      child: Row(
        children: [
          Expanded(
            child: onComplete != null
                ? CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: const EdgeInsetsDirectional.only(
                      start: 6,
                      end: 2,
                    ),
                    title: title,
                    subtitle: Text(subtitle),
                    value: task.completed,
                    onChanged: (checked) => onComplete!(checked ?? false),
                  )
                : ListTile(
                    title: title,
                    subtitle: Text(subtitle),
                    leading: Icon(
                      task.completed
                          ? Icons.check_circle_outline
                          : Icons.radio_button_unchecked,
                    ),
                  ),
          ),
          if (onEdit != null && onDelete != null)
            PopupMenuButton<_TaskAction>(
              tooltip: strings.editTask,
              onSelected: (action) => switch (action) {
                _TaskAction.edit => onEdit!(),
                _TaskAction.delete => onDelete!(),
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _TaskAction.edit,
                  child: Text(strings.edit),
                ),
                PopupMenuItem(
                  value: _TaskAction.delete,
                  child: Text(strings.delete),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

enum _TaskAction { edit, delete }
