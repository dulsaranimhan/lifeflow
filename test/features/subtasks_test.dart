import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/models/subtask.dart';
import 'package:lifeflow/features/tasks/domain/subtask_changes.dart';

void main() {
  const a = Subtask(id: 'a', title: 'Read the brief', position: 0);
  const b = Subtask(id: 'b', title: 'Write intro', position: 1);
  const c = Subtask(id: 'c', title: 'Proofread', position: 2);

  test('no changes', () {
    expect(diffSubtasks([a, b], [a, b]).isEmpty, isTrue);
  });

  test('new, ticked, removed and moved steps', () {
    final changes = diffSubtasks(
      [a, b, c],
      [b.copyWith(done: true), a, const Subtask(title: 'Add references')],
    );
    expect(changes.insert.single.title, 'Add references');
    expect(changes.insert.single.position, 2);
    expect(changes.update.map((s) => (s.id, s.position, s.done)), [
      ('b', 0, true),
      ('a', 1, false),
    ]);
    expect(changes.delete, ['c']);
  });

  test('progress', () {
    expect(subtaskProgress(const []), isNull);
    expect(subtaskProgress([a.copyWith(done: true), b]), 0.5);
  });

  test('to and from the database', () {
    final step = Subtask.fromMap({
      'id': 's1',
      'task_id': 't1',
      'title': 'Step',
      'done': true,
      'position': 3,
    });
    expect(step.done, isTrue);
    expect(step.toMap(), {
      'id': 's1',
      'task_id': 't1',
      'title': 'Step',
      'done': true,
      'position': 3,
    });
  });
}
