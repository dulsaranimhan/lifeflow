import '../../../core/models/subtask.dart';

/// What to send to the database to turn [before] into [after].
class SubtaskChanges {
  const SubtaskChanges({
    required this.insert,
    required this.update,
    required this.delete,
  });

  /// New steps (no id yet).
  final List<Subtask> insert;

  /// Saved steps whose title, done or position changed.
  final List<Subtask> update;

  /// Ids of saved steps that were removed.
  final List<String> delete;

  bool get isEmpty => insert.isEmpty && update.isEmpty && delete.isEmpty;
}

/// Compares the saved steps with the edited list. Positions follow the
/// order of [after].
SubtaskChanges diffSubtasks(List<Subtask> before, List<Subtask> after) {
  final saved = {for (final s in before) s.id: s};
  final insert = <Subtask>[];
  final update = <Subtask>[];
  final kept = <String>{};

  for (var i = 0; i < after.length; i++) {
    final step = after[i].copyWith(position: i);
    final id = step.id;
    if (id == null) {
      insert.add(step);
      continue;
    }
    kept.add(id);
    final old = saved[id];
    if (old == null ||
        old.title != step.title ||
        old.done != step.done ||
        old.position != step.position) {
      update.add(step);
    }
  }

  return SubtaskChanges(
    insert: insert,
    update: update,
    delete: [
      for (final s in before)
        if (s.id != null && !kept.contains(s.id)) s.id!,
    ],
  );
}
