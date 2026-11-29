import '../../core/local_day.dart';

class Habit {
  Habit({
    required this.id,
    required this.title,
    Iterable<String> days = const [],
  }) : completedDays = Set.unmodifiable(days);

  factory Habit.fromJson(Map<String, Object?> json) => Habit(
    id: json['id'] as int,
    title: json['title'] as String,
    days: (json['completedDays'] as List<Object?>).cast<String>(),
  );

  final int id;
  final String title;
  final Set<String> completedDays;

  bool isDone(DateTime day) => completedDays.contains(dayKey(day));

  int streak(DateTime today) {
    var day = isDone(today) ? today : addDays(today, -1);
    var count = 0;
    while (isDone(day)) {
      count++;
      day = addDays(day, -1);
    }
    return count;
  }

  Habit withCheckIn(DateTime day, bool done) {
    final updated = {...completedDays};
    final key = dayKey(day);
    if (done) {
      updated.add(key);
    } else {
      updated.remove(key);
    }
    return Habit(id: id, title: title, days: updated);
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'completedDays': completedDays.toList(),
  };
}
