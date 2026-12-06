import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/focus_session.dart';
import '../../auth/data/auth_providers.dart';
import '../../events/data/event_providers.dart';
import 'focus_repository.dart';

final focusRepositoryProvider = Provider<FocusRepository>((ref) {
  return FocusRepository(Supabase.instance.client);
});

/// Focus sessions in the week (Sunday–Saturday) that contains the day.
final weekFocusProvider = FutureProvider.family<List<FocusSession>, DateTime>((
  ref,
  day,
) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Future.value(const []);
  final start = startOfWeek(day);
  return ref
      .watch(focusRepositoryProvider)
      .fetchBetween(start, start.add(const Duration(days: 7)));
});

/// Saves focus time and refreshes the screens that show it.
final focusActionsProvider = Provider<FocusActions>(FocusActions.new);

class FocusActions {
  FocusActions(this._ref);

  final Ref _ref;

  /// Saves [minutes] of focus that started at [startedAt]. Less than a
  /// minute is not worth saving and is skipped.
  Future<void> save({
    required DateTime startedAt,
    required int minutes,
    String? taskId,
  }) async {
    if (minutes < 1) return;
    await _ref
        .read(focusRepositoryProvider)
        .save(
          FocusSession(
            taskId: taskId,
            startedAt: startedAt,
            minutes: minutes.clamp(1, 180),
          ),
        );
    _ref.invalidate(weekFocusProvider);
  }
}
