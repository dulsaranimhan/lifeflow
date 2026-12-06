import '../../../core/models/event.dart';

/// Every event (and weekly repeat) that starts in [from, to), sorted by
/// start time.
///
/// [events] may hold one-off events in the range and weekly events that
/// started before it; each weekly event is copied to every week it
/// happens in the range. Copies keep the same id and remember the first
/// start in [Event.seriesStart].
List<Event> expandEvents(List<Event> events, DateTime from, DateTime to) {
  final result = <Event>[];
  for (final event in events) {
    if (!event.repeatWeekly) {
      if (!event.startTime.isBefore(from) && event.startTime.isBefore(to)) {
        result.add(event);
      }
      continue;
    }
    result.addAll(weeklyOccurrences(event, from, to));
  }
  result.sort((a, b) => a.startTime.compareTo(b.startTime));
  return result;
}

/// The weeks of a weekly [event] that start in [from, to).
List<Event> weeklyOccurrences(Event event, DateTime from, DateTime to) {
  final first = event.startTime;
  final length = event.duration;
  final until = event.repeatUntil;
  final lastDay = until == null
      ? null
      : DateTime(until.year, until.month, until.day + 1);

  // Jump straight to the first week that can be in range.
  var week = 0;
  if (first.isBefore(from)) {
    week = from.difference(first).inDays ~/ 7;
  }

  final result = <Event>[];
  while (true) {
    // Same weekday and wall-clock time every week.
    final start = DateTime(
      first.year,
      first.month,
      first.day + 7 * week,
      first.hour,
      first.minute,
    );
    if (!start.isBefore(to)) break;
    if (lastDay != null && !start.isBefore(lastDay)) break;
    if (!start.isBefore(from)) {
      result.add(
        event.copyWith(
          startTime: start,
          endTime: start.add(length),
          seriesStart: first,
        ),
      );
    }
    week++;
  }
  return result;
}
