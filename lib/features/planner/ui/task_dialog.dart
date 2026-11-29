import 'package:material_ui/material_ui.dart';

import '../../../app/presentation.dart';
import '../data/planner_models.dart';

String priorityLabel(BuildContext context, TaskPriority value) =>
    switch (value) {
      TaskPriority.low => context.l10n.priorityLow,
      TaskPriority.normal => context.l10n.priorityNormal,
      TaskPriority.high => context.l10n.priorityHigh,
    };

String statusLabel(BuildContext context, TaskStatus value) => switch (value) {
  TaskStatus.todo => context.l10n.statusTodo,
  TaskStatus.doing => context.l10n.statusDoing,
  TaskStatus.done => context.l10n.statusDone,
};

typedef TaskEdit = ({
  String title,
  TaskPriority priority,
  TaskStatus status,
  DateTime? due,
});

Future<void> showTaskDialog(
  BuildContext context, {
  PlannerTask? task,
  required Future<bool> Function(TaskEdit) onSave,
}) => showDialog<void>(
  context: context,
  builder: (_) => _TaskDialog(task: task, onSave: onSave),
);

class _TaskDialog extends StatefulWidget {
  const _TaskDialog({required this.task, required this.onSave});
  final PlannerTask? task;
  final Future<bool> Function(TaskEdit) onSave;

  @override
  State<_TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<_TaskDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title);
  late TaskPriority _priority = widget.task?.priority ?? TaskPriority.normal;
  late TaskStatus _status = widget.task?.status ?? TaskStatus.todo;
  late DateTime? _due = widget.task?.due;
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: _due ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );
    if (value != null && mounted) setState(() => _due = value);
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    final success = await widget.onSave((
      title: _title.text,
      priority: _priority,
      status: _status,
      due: _due,
    ));
    if (!mounted) return;
    setState(() {
      _saving = false;
      _failed = !success;
    });
    if (success) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final dates = MaterialLocalizations.of(context);
    return AlertDialog(
      constraints: const BoxConstraints(maxWidth: 480),
      scrollable: true,
      title: Text(widget.task == null ? strings.newTask : strings.editTask),
      content: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _title,
              autofocus: true,
              maxLength: 160,
              enabled: !_saving,
              decoration: InputDecoration(
                labelText: strings.taskTitle,
                counterText: '',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? strings.enterTitle
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<TaskPriority>(
              initialValue: _priority,
              isExpanded: true,
              decoration: InputDecoration(labelText: strings.priority),
              items: [
                for (final value in TaskPriority.values)
                  DropdownMenuItem(
                    value: value,
                    child: Text(priorityLabel(context, value)),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _priority = value!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<TaskStatus>(
              initialValue: _status,
              isExpanded: true,
              decoration: InputDecoration(labelText: strings.status),
              items: [
                for (final value in TaskStatus.values)
                  DropdownMenuItem(
                    value: value,
                    child: Text(statusLabel(context, value)),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _status = value!),
            ),
            const SizedBox(height: 12),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickDate,
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: Text(
                    _due == null
                        ? strings.chooseDate
                        : dates.formatMediumDate(_due!),
                  ),
                ),
                if (_due != null)
                  IconButton(
                    tooltip: strings.clearDate,
                    onPressed: _saving
                        ? null
                        : () => setState(() => _due = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            if (_failed) ...[
              const SizedBox(height: 8),
              Text(
                strings.saveFailed,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(widget.task == null ? strings.add : strings.save),
        ),
      ],
    );
  }
}
