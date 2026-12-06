import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../events/data/event_providers.dart';
import '../../focus/data/focus_providers.dart';
import '../../tasks/data/task_providers.dart';
import '../domain/week_insights.dart';

/// The week shown on the Insights tab (its Sunday).
final insightsWeekProvider = NotifierProvider<InsightsWeek, DateTime>(
  InsightsWeek.new,
);

class InsightsWeek extends Notifier<DateTime> {
  @override
  DateTime build() => startOfWeek(DateTime.now());

  void previous() =>
      state = startOfWeek(DateTime(state.year, state.month, state.day - 7));

  void next() =>
      state = startOfWeek(DateTime(state.year, state.month, state.day + 7));

  void thisWeek() => state = startOfWeek(DateTime.now());
}

/// Numbers for the week that starts on the given Sunday.
final weekInsightsProvider = FutureProvider.family<WeekInsights, DateTime>((
  ref,
  weekStart,
) async {
  final tasks = await ref.watch(tasksProvider.future);
  final events = await ref.watch(weekEventsProvider(weekStart).future);
  final focus = await ref.watch(weekFocusProvider(weekStart).future);
  return weekInsights(
    weekStart: weekStart,
    tasks: tasks,
    events: events,
    focus: focus,
  );
});
