import 'dart:convert';

import '../../../core/storage/local_values.dart';
import '../../habits/habit.dart';
import 'planner_models.dart';

abstract interface class PlannerRepository {
  Future<PlannerSnapshot> load();
  Future<void> save(PlannerSnapshot snapshot);
}

class LocalPlannerRepository implements PlannerRepository {
  LocalPlannerRepository(this._values);

  static const _key = 'dayby.planner.v2';
  static const _legacyKey = 'dayby.planner.v1';
  final LocalValues _values;

  @override
  Future<PlannerSnapshot> load() async {
    final saved = await _values.read(_key);
    if (saved == null) {
      final legacy = await _values.read(_legacyKey);
      return PlannerSnapshot(
        lists: legacy == null
            ? const []
            : _records(jsonDecode(legacy)).map(PlannerList.fromJson),
      );
    }
    final json = jsonDecode(saved) as Map<String, Object?>;
    return PlannerSnapshot(
      lists: _records(json['lists']).map(PlannerList.fromJson),
      habits: _records(json['habits']).map(Habit.fromJson),
    );
  }

  @override
  Future<void> save(PlannerSnapshot snapshot) => _values.write(
    _key,
    jsonEncode({
      'lists': snapshot.lists.map((list) => list.toJson()).toList(),
      'habits': snapshot.habits.map((habit) => habit.toJson()).toList(),
    }),
  );

  static Iterable<Map<String, Object?>> _records(Object? json) =>
      (json as List<Object?>).cast<Map<String, Object?>>();
}
