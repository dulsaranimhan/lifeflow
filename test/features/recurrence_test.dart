import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/models/event.dart';
import 'package:lifeflow/features/events/domain/recurrence.dart';
import 'package:lifeflow/features/notifications/domain/reminder_plan.dart';

void main() {
  // Monday 2 Nov 2026, 10:00–12:00.
  final lecture = Event(
    id: 'lec',
    title: 'Lecture',
    startTime: DateTime(2026, 11, 2, 10),
    endTime: DateTime(2026, 11, 2, 12),
    repeatWeekly: true,
  );

  test('a weekly event shows up every week in range', () {
    final weeks = weeklyOccurrences(
      lecture,
      DateTime(2026, 11, 29),
      DateTime(2026, 12, 13),
    );
    expect(weeks.map((e) => e.startTime), [
      DateTime(2026, 11, 30, 10),
      DateTime(2026, 12, 7, 10),
    ]);
    expect(weeks.first.endTime, DateTime(2026, 11, 30, 12));
    expect(weeks.first.id, 'lec');
    expect(weeks.first.seriesStart, lecture.startTime);
    expect(weeks.first.isRepeat, isTrue);
  });

  test('the first week is not a repeat', () {
    final first = weeklyOccurrences(
      lecture,
      DateTime(2026, 11, 2),
      DateTime(2026, 11, 3),
    ).single;
    expect(first.startTime, lecture.startTime);
    expect(first.isRepeat, isFalse);
  });

  test('stops after the until date (inclusive)', () {
    final until = lecture.copyWith(repeatUntil: DateTime(2026, 11, 16));
    final weeks = weeklyOccurrences(
      until,
      DateTime(2026, 11, 1),
      DateTime(2026, 12, 31),
    );
    expect(weeks.map((e) => e.startTime.day), [2, 9, 16]);
  });

  test('nothing before the first week', () {
    expect(
      weeklyOccurrences(lecture, DateTime(2026, 10, 1), DateTime(2026, 11, 1)),
      isEmpty,
    );
  });

  test('expandEvents mixes one-off and weekly events by time', () {
    final meeting = Event(
      id: 'm',
      title: 'Meeting',
      startTime: DateTime(2026, 12, 7, 9),
      endTime: DateTime(2026, 12, 7, 9, 30),
    );
    final outside = Event(
      id: 'o',
      title: 'Old',
      startTime: DateTime(2026, 11, 1, 9),
      endTime: DateTime(2026, 11, 1, 10),
    );
    final day = expandEvents(
      [lecture, meeting, outside],
      DateTime(2026, 12, 7),
      DateTime(2026, 12, 8),
    );
    expect(day.map((e) => e.title), ['Meeting', 'Lecture']);
  });

  test('each week gets its own reminder', () {
    final weeks = weeklyOccurrences(
      lecture,
      DateTime(2026, 12, 6),
      DateTime(2026, 12, 20),
    );
    final reminders = planReminders(
      now: DateTime(2026, 12, 6),
      tasks: const [],
      events: weeks,
      travelMinFor: (_) => 0,
      horizon: const Duration(days: 14),
    );
    expect(reminders, hasLength(2));
    expect(reminders[0].id, isNot(reminders[1].id));
  });

  test('repeat fields go to and from the database', () {
    final saved = lecture.copyWith(repeatUntil: DateTime(2027, 3, 1));
    final map = saved.toMap();
    expect(map['repeat_weekly'], true);
    expect(map['repeat_until'], '2027-03-01');
    final back = Event.fromMap({...map, 'id': 'lec'});
    expect(back.repeatWeekly, isTrue);
    expect(back.repeatUntil, DateTime(2027, 3, 1));
    expect(Event.fromMap({...map, 'repeat_weekly': null}).repeatWeekly, false);
  });
}
