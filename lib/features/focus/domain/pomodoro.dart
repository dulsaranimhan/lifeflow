/// Focus or break.
enum PomodoroPhase { focus, rest }

/// A 25/5 Pomodoro timer worked out from clock times, so it stays right
/// even if the app was in the background.
///
/// Immutable: every action returns a new timer.
class Pomodoro {
  const Pomodoro._({
    required this.phase,
    required this.focusLength,
    required this.restLength,
    required this.phaseStartedAt,
    this.endsAt,
    this.pausedLeft,
  });

  /// A timer ready to start a focus block.
  factory Pomodoro.ready({
    Duration focusLength = const Duration(minutes: 25),
    Duration restLength = const Duration(minutes: 5),
  }) => Pomodoro._(
    phase: PomodoroPhase.focus,
    focusLength: focusLength,
    restLength: restLength,
    phaseStartedAt: null,
    pausedLeft: focusLength,
  );

  final PomodoroPhase phase;
  final Duration focusLength;
  final Duration restLength;

  /// When the current phase was first started (null before the start).
  final DateTime? phaseStartedAt;

  /// When the current phase ends, while running.
  final DateTime? endsAt;

  /// Time left, while paused (or before the first start).
  final Duration? pausedLeft;

  bool get isRunning => endsAt != null;

  bool get hasStarted => phaseStartedAt != null;

  Duration get phaseLength =>
      phase == PomodoroPhase.focus ? focusLength : restLength;

  Duration remaining(DateTime now) {
    final end = endsAt;
    if (end == null) return pausedLeft ?? Duration.zero;
    final left = end.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Share of the phase already done, 0 to 1.
  double progress(DateTime now) {
    final total = phaseLength.inMilliseconds;
    if (total == 0) return 1;
    return 1 - remaining(now).inMilliseconds / total;
  }

  bool isFinished(DateTime now) => isRunning && remaining(now) == Duration.zero;

  /// Whole minutes focused so far in this focus block (paused time is not
  /// counted). Zero during a break.
  int focusedMinutes(DateTime now) {
    if (phase != PomodoroPhase.focus) return 0;
    return (focusLength - remaining(now)).inMinutes;
  }

  Pomodoro start(DateTime now) => _copy(
    phaseStartedAt: phaseStartedAt ?? now,
    endsAt: now.add(remaining(now)),
    pausedLeft: null,
  );

  Pomodoro pause(DateTime now) =>
      isRunning ? _copy(endsAt: null, pausedLeft: remaining(now)) : this;

  /// Moves to the next phase: focus → break → focus. The break starts
  /// right away; a new focus block waits for [start].
  Pomodoro next(DateTime now) {
    if (phase == PomodoroPhase.focus) {
      return Pomodoro._(
        phase: PomodoroPhase.rest,
        focusLength: focusLength,
        restLength: restLength,
        phaseStartedAt: now,
        endsAt: now.add(restLength),
      );
    }
    return Pomodoro.ready(focusLength: focusLength, restLength: restLength);
  }

  Pomodoro _copy({
    Object? phaseStartedAt = _keep,
    Object? endsAt = _keep,
    Object? pausedLeft = _keep,
  }) => Pomodoro._(
    phase: phase,
    focusLength: focusLength,
    restLength: restLength,
    phaseStartedAt: phaseStartedAt == _keep
        ? this.phaseStartedAt
        : phaseStartedAt as DateTime?,
    endsAt: endsAt == _keep ? this.endsAt : endsAt as DateTime?,
    pausedLeft: pausedLeft == _keep ? this.pausedLeft : pausedLeft as Duration?,
  );
}

const _keep = Object();

/// "24:59" style label.
String formatCountdown(Duration d) {
  final seconds = (d.inMilliseconds / 1000).ceil();
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
