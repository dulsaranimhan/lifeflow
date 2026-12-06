import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/focus/domain/pomodoro.dart';

void main() {
  final t0 = DateTime(2026, 12, 7, 9);
  DateTime at(int minutes, [int seconds = 0]) =>
      t0.add(Duration(minutes: minutes, seconds: seconds));

  test('starts with 25 minutes of focus', () {
    final p = Pomodoro.ready();
    expect(p.phase, PomodoroPhase.focus);
    expect(p.isRunning, isFalse);
    expect(p.remaining(t0), const Duration(minutes: 25));
  });

  test('counts down from clock times', () {
    final p = Pomodoro.ready().start(t0);
    expect(p.remaining(at(10)), const Duration(minutes: 15));
    expect(p.progress(at(10)), closeTo(0.4, 0.001));
    expect(p.focusedMinutes(at(10, 30)), 10);
    expect(p.isFinished(at(24, 59)), isFalse);
    expect(p.isFinished(at(25)), isTrue);
    expect(p.remaining(at(40)), Duration.zero);
  });

  test('pause keeps the time left', () {
    var p = Pomodoro.ready().start(t0).pause(at(5));
    expect(p.isRunning, isFalse);
    expect(p.remaining(at(30)), const Duration(minutes: 20));
    p = p.start(at(30));
    expect(p.remaining(at(40)), const Duration(minutes: 10));
    // Paused time is not counted as focus.
    expect(p.focusedMinutes(at(40)), 15);
    expect(p.phaseStartedAt, t0);
  });

  test('focus is followed by a 5 minute break, then a new focus', () {
    var p = Pomodoro.ready().start(t0).next(at(25));
    expect(p.phase, PomodoroPhase.rest);
    expect(p.isRunning, isTrue);
    expect(p.remaining(at(27)), const Duration(minutes: 3));
    expect(p.focusedMinutes(at(27)), 0);

    p = p.next(at(30));
    expect(p.phase, PomodoroPhase.focus);
    expect(p.isRunning, isFalse);
    expect(p.remaining(at(31)), const Duration(minutes: 25));
  });

  test('formatCountdown', () {
    expect(formatCountdown(const Duration(minutes: 25)), '25:00');
    expect(formatCountdown(const Duration(minutes: 4, seconds: 5)), '04:05');
    expect(formatCountdown(const Duration(milliseconds: 59100)), '01:00');
    expect(formatCountdown(Duration.zero), '00:00');
  });
}
