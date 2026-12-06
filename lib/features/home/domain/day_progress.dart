import '../../../core/models/task.dart';

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// Today's tasks: done today vs. done today + still due by tonight.
class DayProgress {
  const DayProgress({required this.done, required this.total});

  final int done;
  final int total;

  /// 0–1. An empty day counts as 0.
  double get fraction => total == 0 ? 0 : done / total;

  bool get allDone => total > 0 && done == total;
}

/// [pending] tasks due today or overdue still count toward today's total.
/// [completedAt] are the finish times of done tasks.
DayProgress todayProgress({
  required List<Task> pending,
  required Iterable<DateTime> completedAt,
  required DateTime now,
}) {
  final today = _day(now);
  final tomorrow = today.add(const Duration(days: 1));
  final done = completedAt.where((t) => _day(t) == today).length;
  final dueLeft = pending.where((task) {
    final d = task.deadline;
    return d != null && d.isBefore(tomorrow);
  }).length;
  return DayProgress(done: done, total: done + dueLeft);
}

/// Days in a row with at least one finished task, counting back from
/// today. If nothing is finished yet today, the streak from yesterday
/// still counts, so it does not reset in the morning.
int currentStreak(Iterable<DateTime> completedAt, DateTime now) {
  final days = completedAt.map(_day).toSet();
  var day = _day(now);
  if (!days.contains(day)) {
    day = DateTime(day.year, day.month, day.day - 1);
  }
  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return streak;
}
