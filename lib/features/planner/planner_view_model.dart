import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/local_day.dart';
import '../habits/habit.dart';
import 'data/planner_models.dart';
import 'data/planner_repository.dart';

class PlannerViewModel extends ChangeNotifier {
  PlannerViewModel(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    unawaited(reload());
  }

  final PlannerRepository _repository;
  final DateTime Function() _now;
  PlannerSnapshot _snapshot = PlannerSnapshot();
  Future<void> _pending = Future.value();
  bool _loading = true;
  bool _loadFailed = false;
  bool _disposed = false;

  List<PlannerList> get lists => _snapshot.lists;
  List<Habit> get habits => _snapshot.habits;
  Iterable<PlannerTask> get tasks => lists.expand((list) => list.tasks);
  bool get loading => _loading;
  bool get loadFailed => _loadFailed;
  DateTime get today => localDay(_now());
  TaskProgress get progress => TaskProgress.fromTasks(tasks);
  Iterable<PlannerTask> tasksOn(DateTime day) =>
      tasks.where((task) => task.due == localDay(day));

  Future<void> reload() => _queue(() async {
    _loading = true;
    _publish();
    try {
      _snapshot = await _repository.load();
      _loadFailed = false;
    } catch (_) {
      _loadFailed = true;
    } finally {
      _loading = false;
      _publish();
    }
  });

  Future<bool> addList(String input) => _save((current) {
    final title = input.trim();
    if (title.isEmpty) return null;
    final nextId = current.lists.map((list) => list.id).fold(0, math.max) + 1;
    return current.withLists([
      ...current.lists,
      PlannerList(id: nextId, title: title),
    ]);
  });

  Future<bool> addTask(
    int listId,
    String input, {
    TaskPriority priority = TaskPriority.normal,
    TaskStatus status = TaskStatus.todo,
    DateTime? due,
  }) => _updateTasks(listId, (tasks) {
    final title = input.trim();
    if (title.isEmpty) return null;
    final nextId = tasks.map((task) => task.id).fold(0, math.max) + 1;
    return [
      ...tasks,
      PlannerTask(
        id: nextId,
        title: title,
        priority: priority,
        due: due == null ? null : localDay(due),
      ).withStatus(status, today),
    ];
  });

  Future<bool> editTask(
    int listId,
    int taskId, {
    required String title,
    required TaskPriority priority,
    required TaskStatus status,
    required DateTime? due,
  }) => _updateTask(listId, taskId, (previous) {
    final clean = title.trim();
    if (clean.isEmpty) return null;
    final updated = previous.withStatus(status, today);
    return PlannerTask(
      id: taskId,
      title: clean,
      priority: priority,
      status: status,
      due: due == null ? null : localDay(due),
      completedOn: updated.completedOn,
    );
  });

  Future<bool> setTaskCompleted(int listId, int taskId, bool completed) =>
      _updateTask(
        listId,
        taskId,
        (task) => task.withStatus(
          completed ? TaskStatus.done : TaskStatus.todo,
          today,
        ),
      );

  Future<bool> deleteTask(int listId, int taskId) =>
      _updateTasks(listId, (tasks) => tasks.where((task) => task.id != taskId));

  Future<bool> deleteList(int id) => _save(
    (current) =>
        current.withLists(current.lists.where((item) => item.id != id)),
  );

  Future<bool> deleteHabit(int id) => _save(
    (current) =>
        current.withHabits(current.habits.where((item) => item.id != id)),
  );

  Future<bool> addHabit(String input) => _save((current) {
    final title = input.trim();
    if (title.isEmpty) return null;
    final nextId =
        current.habits.map((habit) => habit.id).fold(0, math.max) + 1;
    return current.withHabits([
      ...current.habits,
      Habit(id: nextId, title: title),
    ]);
  });

  Future<bool> setHabitCompleted(int habitId, DateTime day, bool done) => _save(
    (current) => current.withHabits(
      current.habits.map(
        (habit) => habit.id == habitId ? habit.withCheckIn(day, done) : habit,
      ),
    ),
  );

  Future<bool> _updateTask(
    int listId,
    int taskId,
    PlannerTask? Function(PlannerTask) update,
  ) => _updateTasks(listId, (tasks) {
    final index = tasks.indexWhere((task) => task.id == taskId);
    if (index < 0) return null;
    final updated = update(tasks[index]);
    return updated == null ? null : ([...tasks]..[index] = updated);
  });

  Future<bool> _updateTasks(
    int listId,
    Iterable<PlannerTask>? Function(List<PlannerTask>) update,
  ) => _save((current) {
    final index = current.lists.indexWhere((list) => list.id == listId);
    if (index == -1) return null;
    final list = current.lists[index];
    final tasks = update(list.tasks);
    if (tasks == null) return null;
    return current.withLists(
      [...current.lists]..[index] = list.withTasks(tasks),
    );
  });

  Future<bool> _save(PlannerSnapshot? Function(PlannerSnapshot) change) =>
      _queue(() async {
        if (_loadFailed || _disposed) return false;
        final updated = change(_snapshot);
        if (updated == null) return false;
        try {
          await _repository.save(updated);
        } catch (_) {
          return false;
        }
        _snapshot = updated;
        _publish();
        return true;
      });

  Future<T> _queue<T>(Future<T> Function() operation) {
    // Calculate each change after the previous write to avoid stale snapshots.
    final result = _pending.then((_) => operation());
    _pending = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return result;
  }

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
