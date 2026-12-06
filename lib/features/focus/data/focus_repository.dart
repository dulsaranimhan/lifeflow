import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/focus_session.dart';

/// Saves and reads the signed-in user's focus sessions.
class FocusRepository {
  FocusRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'focus_sessions';

  Future<void> save(FocusSession session) async {
    await _client.from(_table).insert(session.toMap());
  }

  /// Sessions started in [from, to), oldest first.
  Future<List<FocusSession>> fetchBetween(DateTime from, DateTime to) async {
    final rows = await _client
        .from(_table)
        .select()
        .gte('started_at', from.toUtc().toIso8601String())
        .lt('started_at', to.toUtc().toIso8601String())
        .order('started_at', ascending: true);
    return rows.map(FocusSession.fromMap).toList();
  }
}
