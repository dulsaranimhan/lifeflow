import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/models/event.dart';
import 'package:lifeflow/core/models/focus_session.dart';
import 'package:lifeflow/core/models/task.dart';
import 'package:lifeflow/features/insights/domain/week_insights.dart';

void main() {
  // Sunday 6 Dec 2026.
  final week = DateTime(2026, 12, 6);

  Task done(String title, DateTime at, {DateTime? deadline}) => Task(
    title: title,
    status: TaskStatus.done,
    completedAt: at,
    deadline: deadline,
  );

  test('counts tasks done, on time and by day', () {
    final insights = weekInsights(
      weekStart: week,
      tasks: [
        // Monday, before its deadline.
        done(
          'a',
          DateTime(2026, 12, 7, 10),
          deadline: DateTime(2026, 12, 7, 12),
        ),
        // Wednesday, late.
        done(
          'b',
          DateTime(2026, 12, 9, 20),
          deadline: DateTime(2026, 12, 8, 23),
        ),
        // Wednesday, no deadline.
        done('c', DateTime(2026, 12, 9, 9)),
        // Last week: not counted.
        done('d', DateTime(2026, 12, 5, 9)),
        // Pending: not counted as done.
        Task(title: 'e', deadline: DateTime(2026, 12, 11, 9)),
      ],
      events: const [],
      focus: const [],
    );
    expect(insights.tasksDone, 3);
    expect(insights.doneByDay, [0, 1, 0, 2, 0, 0, 0]);
    expect(insights.withDeadlineCount, 2);
    expect(insights.onTimePercent, 50);
  });

  test('adds focus minutes per day', () {
    final insights = weekInsights(
      weekStart: week,
      tasks: const [],
      events: const [],
      focus: [
        FocusSession(startedAt: DateTime(2026, 12, 6, 9), minutes: 25),
        FocusSession(startedAt: DateTime(2026, 12, 6, 10), minutes: 12),
        FocusSession(startedAt: DateTime(2026, 12, 12, 22), minutes: 25),
      ],
    );
    expect(insights.focusByDay, [37, 0, 0, 0, 0, 0, 25]);
    expect(insights.focusMinutes, 62);
  });

  test('busiest day counts events and deadlines', () {
    Event at(int day) => Event(
      title: 'e$day',
      startTime: DateTime(2026, 12, day, 9),
      endTime: DateTime(2026, 12, day, 10),
    );
    final insights = weekInsights(
      weekStart: week,
      tasks: [Task(title: 'due', deadline: DateTime(2026, 12, 10, 17))],
      events: [at(8), at(10), at(10), at(11)],
      focus: const [],
    );
    expect(insights.busyByDay, [0, 0, 1, 0, 3, 1, 0]);
    expect(insights.busiestDay, 4); // Thursday
  });

  test('an empty week has no on-time share or busiest day', () {
    final insights = weekInsights(
      weekStart: week,
      tasks: const [],
      events: const [],
      focus: const [],
    );
    expect(insights.tasksDone, 0);
    expect(insights.onTimePercent, isNull);
    expect(insights.busiestDay, isNull);
  });

  test('completed_at is read from the database', () {
    final task = Task.fromMap({
      'title': 'x',
      'status': 'done',
      'completed_at': '2026-12-07T04:30:00Z',
    });
    expect(task.completedAt, DateTime.utc(2026, 12, 7, 4, 30).toLocal());
    expect(task.toMap().containsKey('completed_at'), isFalse);
  });
}
