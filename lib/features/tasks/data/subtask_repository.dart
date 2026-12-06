import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/subtask.dart';
import '../domain/subtask_changes.dart';

/// Reads and saves checklist steps of the signed-in user's tasks.
class SubtaskRepository {
  SubtaskRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'subtasks';

  /// All of the user's steps, grouped by task id and in order.
  Future<Map<String, List<Subtask>>> fetchAll() async {
    final rows = await _client
        .from(_table)
        .select()
        .order('task_id')
        .order('position');
    final byTask = <String, List<Subtask>>{};
    for (final step in rows.map(Subtask.fromMap)) {
      byTask.putIfAbsent(step.taskId!, () => []).add(step);
    }
    return byTask;
  }

  /// Applies [changes] to the steps of task [taskId].
  Future<void> apply(String taskId, SubtaskChanges changes) async {
    if (changes.delete.isNotEmpty) {
      await _client.from(_table).delete().inFilter('id', changes.delete);
    }
    for (final step in changes.update) {
      await _client
          .from(_table)
          .update({
            'title': step.title,
            'done': step.done,
            'position': step.position,
          })
          .eq('id', step.id!);
    }
    if (changes.insert.isNotEmpty) {
      await _client.from(_table).insert([
        for (final step in changes.insert)
          {
            'task_id': taskId,
            'title': step.title,
            'done': step.done,
            'position': step.position,
          },
      ]);
    }
  }

  Future<void> setDone(Subtask step, bool done) async {
    await _client.from(_table).update({'done': done}).eq('id', step.id!);
  }
}
