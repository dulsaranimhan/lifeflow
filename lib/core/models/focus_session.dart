/// Time spent on the focus timer (`focus_sessions` table).
class FocusSession {
  const FocusSession({
    this.id,
    this.taskId,
    required this.startedAt,
    required this.minutes,
  });

  final String? id;

  /// The task the user focused on, if any.
  final String? taskId;
  final DateTime startedAt;
  final int minutes;

  factory FocusSession.fromMap(Map<String, dynamic> map) {
    return FocusSession(
      id: map['id'] as String?,
      taskId: map['task_id'] as String?,
      startedAt: DateTime.parse(map['started_at'] as String).toLocal(),
      minutes: (map['minutes'] as num).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'task_id': taskId,
      'started_at': startedAt.toUtc().toIso8601String(),
      'minutes': minutes,
    };
  }
}
