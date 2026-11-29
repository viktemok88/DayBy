import '../../../core/local_day.dart';
import '../../habits/habit.dart';

enum TaskPriority { low, normal, high }

enum TaskStatus { todo, doing, done }

class PlannerTask {
  const PlannerTask({
    required this.id,
    required this.title,
    this.priority = TaskPriority.normal,
    this.status = TaskStatus.todo,
    this.due,
    this.completedOn,
  });

  factory PlannerTask.fromJson(Map<String, Object?> json) => PlannerTask(
    id: json['id'] as int,
    title: json['title'] as String,
    // v1 saved a checkbox without a date. Preserve it without assigning an
    // invented completion day.
    status: switch (json['status']) {
      final String name => TaskStatus.values.byName(name),
      _ => json['completed'] == true ? TaskStatus.done : TaskStatus.todo,
    },
    priority: switch (json['priority']) {
      final String name => TaskPriority.values.byName(name),
      _ => TaskPriority.normal,
    },
    due: _dayFromJson(json['due']),
    completedOn: _dayFromJson(json['completedOn']),
  );

  final int id;
  final String title;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime? due;
  final DateTime? completedOn;

  bool get completed => status == TaskStatus.done;

  PlannerTask withStatus(TaskStatus value, DateTime today) => PlannerTask(
    id: id,
    title: title,
    priority: priority,
    status: value,
    due: due,
    completedOn: value == TaskStatus.done
        ? (completed ? completedOn : today)
        : null,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'priority': priority.name,
    'status': status.name,
    'due': due == null ? null : dayKey(due!),
    'completedOn': completedOn == null ? null : dayKey(completedOn!),
  };
}

DateTime? _dayFromJson(Object? value) =>
    value == null ? null : localDay(DateTime.parse(value as String));

class PlannerList {
  PlannerList({
    required this.id,
    required this.title,
    Iterable<PlannerTask> tasks = const [],
  }) : tasks = List.unmodifiable(tasks);

  factory PlannerList.fromJson(Map<String, Object?> json) => PlannerList(
    id: json['id'] as int,
    title: json['title'] as String,
    tasks: (json['tasks'] as List<Object?>).cast<Map<String, Object?>>().map(
      PlannerTask.fromJson,
    ),
  );

  final int id;
  final String title;
  final List<PlannerTask> tasks;

  PlannerList withTasks(Iterable<PlannerTask> value) =>
      PlannerList(id: id, title: title, tasks: value);

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'tasks': tasks.map((task) => task.toJson()).toList(),
  };
}

class PlannerSnapshot {
  PlannerSnapshot({
    Iterable<PlannerList> lists = const [],
    Iterable<Habit> habits = const [],
  }) : lists = List.unmodifiable(lists),
       habits = List.unmodifiable(habits);

  final List<PlannerList> lists;
  final List<Habit> habits;

  PlannerSnapshot withLists(Iterable<PlannerList> value) =>
      PlannerSnapshot(lists: value, habits: habits);

  PlannerSnapshot withHabits(Iterable<Habit> value) =>
      PlannerSnapshot(lists: lists, habits: value);
}

class TaskProgress {
  const TaskProgress({required this.total, required this.completed});

  factory TaskProgress.fromTasks(Iterable<PlannerTask> tasks) {
    var total = 0;
    var completed = 0;
    for (final task in tasks) {
      total++;
      if (task.completed) completed++;
    }
    return TaskProgress(total: total, completed: completed);
  }

  final int total;
  final int completed;

  double get fraction => total == 0 ? 0 : completed / total;
  int get percent => (fraction * 100).round();
}
