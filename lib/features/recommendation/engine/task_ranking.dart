import '../../../core/models/task.dart';
import 'energy.dart';

/// Orders tasks by: earliest deadline first (no deadline last), then highest
/// priority, then shorter duration.
int compareTasks(Task a, Task b) {
  final byDeadline = _compareDeadlines(a.deadline, b.deadline);
  if (byDeadline != 0) return byDeadline;

  // TaskPriority is declared high, medium, low, so a lower index wins.
  final byPriority = a.priority.index.compareTo(b.priority.index);
  if (byPriority != 0) return byPriority;

  return a.durationMin.compareTo(b.durationMin);
}

int _compareDeadlines(DateTime? a, DateTime? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return a.compareTo(b);
}

/// Returns a new list sorted with [compareTasks].
List<Task> rankTasks(Iterable<Task> tasks) {
  return tasks.toList()..sort(compareTasks);
}

/// Due within this long (or overdue) counts as urgent, so energy never
/// pushes it down.
const urgentWithin = Duration(hours: 24);

bool isUrgent(Task task, DateTime now) {
  final deadline = task.deadline;
  return deadline != null && deadline.isBefore(now.add(urgentWithin));
}

/// Like [rankTasks], but fits the order to the user's [energy]:
///
/// - urgent tasks (overdue or due within 24 hours) always come first, in
///   the usual order;
/// - high energy: the rest go by priority first, so hard, important work
///   lands in the sharpest hours;
/// - low energy: light tasks (≤ [lightTaskMaxMin] min) come first;
/// - medium energy: the usual order.
List<Task> rankTasksForEnergy(
  Iterable<Task> tasks, {
  required DateTime now,
  required EnergyLevel energy,
}) {
  if (energy == EnergyLevel.medium) return rankTasks(tasks);
  final urgent = rankTasks(tasks.where((t) => isUrgent(t, now)));
  final rest = tasks.where((t) => !isUrgent(t, now)).toList()
    ..sort(switch (energy) {
      EnergyLevel.high => _priorityFirst,
      _ => _lightFirst,
    });
  return [...urgent, ...rest];
}

int _priorityFirst(Task a, Task b) {
  final byPriority = a.priority.index.compareTo(b.priority.index);
  return byPriority != 0 ? byPriority : compareTasks(a, b);
}

int _lightFirst(Task a, Task b) {
  final aLight = a.durationMin <= lightTaskMaxMin;
  final bLight = b.durationMin <= lightTaskMaxMin;
  if (aLight != bLight) return aLight ? -1 : 1;
  return compareTasks(a, b);
}
