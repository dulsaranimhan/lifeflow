import '../../../core/models/event.dart';
import '../../../core/models/focus_session.dart';
import '../../../core/models/task.dart';

/// Numbers for one week (Sunday–Saturday) on the Insights tab.
class WeekInsights {
  const WeekInsights({
    required this.weekStart,
    required this.doneByDay,
    required this.focusByDay,
    required this.busyByDay,
    required this.onTimeCount,
    required this.withDeadlineCount,
  });

  /// Sunday 00:00.
  final DateTime weekStart;

  /// Tasks completed on each day, Sunday first.
  final List<int> doneByDay;

  /// Focus minutes on each day, Sunday first.
  final List<int> focusByDay;

  /// Events plus task deadlines on each day, Sunday first.
  final List<int> busyByDay;

  /// Completed tasks that were done before their deadline.
  final int onTimeCount;

  /// Completed tasks that had a deadline.
  final int withDeadlineCount;

  int get tasksDone => doneByDay.fold(0, (a, b) => a + b);

  int get focusMinutes => focusByDay.fold(0, (a, b) => a + b);

  /// Share of tasks with a deadline that were done on time, 0–100, or null
  /// when no completed task had a deadline.
  int? get onTimePercent => withDeadlineCount == 0
      ? null
      : (onTimeCount * 100 / withDeadlineCount).round();

  /// Index (0 = Sunday) of the day with the most events and deadlines, or
  /// null for an empty week. Ties go to the earlier day.
  int? get busiestDay {
    var best = -1;
    var most = 0;
    for (var i = 0; i < busyByDay.length; i++) {
      if (busyByDay[i] > most) {
        most = busyByDay[i];
        best = i;
      }
    }
    return best < 0 ? null : best;
  }
}

/// Works out the week's numbers from tasks, the week's events (with weekly
/// repeats already expanded) and focus sessions.
WeekInsights weekInsights({
  required DateTime weekStart,
  required List<Task> tasks,
  required List<Event> events,
  required List<FocusSession> focus,
}) {
  final start = DateTime(weekStart.year, weekStart.month, weekStart.day);
  int? dayOf(DateTime t) {
    final hours = DateTime(t.year, t.month, t.day).difference(start).inHours;
    // Round so a daylight-saving hour can't shift the day.
    final i = (hours / 24).round();
    return i >= 0 && i < 7 ? i : null;
  }

  final done = List.filled(7, 0);
  final minutes = List.filled(7, 0);
  final busy = List.filled(7, 0);
  var onTime = 0;
  var withDeadline = 0;

  for (final task in tasks) {
    final completed = task.completedAt;
    if (task.isDone && completed != null) {
      final i = dayOf(completed);
      if (i != null) {
        done[i]++;
        final deadline = task.deadline;
        if (deadline != null) {
          withDeadline++;
          if (!completed.isAfter(deadline)) onTime++;
        }
      }
    }
    final deadline = task.deadline;
    if (deadline != null) {
      final i = dayOf(deadline);
      if (i != null) busy[i]++;
    }
  }

  for (final event in events) {
    final i = dayOf(event.startTime);
    if (i != null) busy[i]++;
  }

  for (final session in focus) {
    final i = dayOf(session.startedAt);
    if (i != null) minutes[i] += session.minutes;
  }

  return WeekInsights(
    weekStart: start,
    doneByDay: done,
    focusByDay: minutes,
    busyByDay: busy,
    onTimeCount: onTime,
    withDeadlineCount: withDeadline,
  );
}
