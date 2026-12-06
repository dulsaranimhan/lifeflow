/// One checklist step inside a task (`subtasks` table).
class Subtask {
  const Subtask({
    this.id,
    this.taskId,
    required this.title,
    this.done = false,
    this.position = 0,
  });

  /// Null until the row is inserted.
  final String? id;
  final String? taskId;
  final String title;
  final bool done;

  /// Order inside the task, from 0.
  final int position;

  factory Subtask.fromMap(Map<String, dynamic> map) {
    return Subtask(
      id: map['id'] as String?,
      taskId: map['task_id'] as String?,
      title: map['title'] as String,
      done: (map['done'] as bool?) ?? false,
      position: (map['position'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      'title': title,
      'done': done,
      'position': position,
    };
  }

  Subtask copyWith({String? title, bool? done, int? position}) {
    return Subtask(
      id: id,
      taskId: taskId,
      title: title ?? this.title,
      done: done ?? this.done,
      position: position ?? this.position,
    );
  }
}

/// Done share of [steps], 0–1, or null when there are no steps.
double? subtaskProgress(List<Subtask> steps) {
  if (steps.isEmpty) return null;
  return steps.where((s) => s.done).length / steps.length;
}
