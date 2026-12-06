import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/event.dart';
import '../../../core/models/profile.dart';
import '../../../core/models/task.dart';
import '../../events/data/event_repository.dart';
import 'home_data.dart';

/// Read-only queries used by the Home screen.
///
/// Creating and editing tasks/events lives in the tasks and events features.
class HomeRepository {
  HomeRepository(this._client);

  final SupabaseClient _client;

  Future<HomeData> load(String userId, DateTime now) async {
    final results = await Future.wait([
      _profile(userId),
      _pendingTasks(userId),
      _eventsOn(userId, now),
      _completedSince(userId, now.subtract(const Duration(days: 60))),
    ]);
    return HomeData(
      profile: results[0] as Profile?,
      pendingTasks: results[1] as List<Task>,
      eventsToday: results[2] as List<Event>,
      completedAt: results[3] as List<DateTime>,
    );
  }

  Future<Profile?> _profile(String userId) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }

  Future<List<Task>> _pendingTasks(String userId) async {
    final rows = await _client
        .from('tasks')
        .select()
        .eq('user_id', userId)
        .eq('status', TaskStatus.pending.name)
        .order('deadline', ascending: true, nullsFirst: false);
    return rows.map(Task.fromMap).toList();
  }

  /// Finish times of tasks done since [from], for the streak.
  Future<List<DateTime>> _completedSince(String userId, DateTime from) async {
    final rows = await _client
        .from('tasks')
        .select('completed_at')
        .eq('user_id', userId)
        .eq('status', TaskStatus.done.name)
        .gte('completed_at', from.toUtc().toIso8601String());
    return [
      for (final row in rows)
        if (row['completed_at'] != null)
          DateTime.parse(row['completed_at'] as String).toLocal(),
    ];
  }

  Future<List<Event>> _eventsOn(String userId, DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    return fetchEventsBetween(
      _client,
      start,
      start.add(const Duration(days: 1)),
      userId: userId,
    );
  }
}
