import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/subtask.dart';
import '../../../core/models/task.dart';
import '../../auth/data/auth_providers.dart';
import '../../home/data/home_providers.dart';
import '../domain/subtask_changes.dart';
import 'subtask_repository.dart';
import 'task_repository.dart';

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepository(Supabase.instance.client);
});

/// All of the signed-in user's tasks (pending and completed).
final tasksProvider = FutureProvider<List<Task>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Future.value(const []);
  return ref.watch(taskRepositoryProvider).fetchAll();
});

final subtaskRepositoryProvider = Provider<SubtaskRepository>((ref) {
  return SubtaskRepository(Supabase.instance.client);
});

/// Checklist steps of every task, by task id.
final subtasksProvider = FutureProvider<Map<String, List<Subtask>>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Future.value(const {});
  return ref.watch(subtaskRepositoryProvider).fetchAll();
});

/// Steps of one task (empty while loading or when there are none).
final taskStepsProvider = Provider.family<List<Subtask>, String?>((ref, id) {
  if (id == null) return const [];
  return ref.watch(subtasksProvider).value?[id] ?? const [];
});

/// Changes tasks and refreshes every screen that shows them.
final taskActionsProvider = Provider<TaskActions>(TaskActions.new);

class TaskActions {
  TaskActions(this._ref);

  final Ref _ref;

  TaskRepository get _repo => _ref.read(taskRepositoryProvider);

  /// Saves [task] and, when given, its checklist [steps] (compared with
  /// the [savedSteps] it had before). Returns the saved task.
  Future<Task> save(
    Task task, {
    List<Subtask>? steps,
    List<Subtask> savedSteps = const [],
  }) async {
    final saved = task.id == null
        ? await _repo.create(task)
        : await _repo.update(task);
    if (steps != null) {
      final changes = diffSubtasks(savedSteps, steps);
      if (!changes.isEmpty) {
        await _ref.read(subtaskRepositoryProvider).apply(saved.id!, changes);
      }
    }
    _refresh();
    return saved;
  }

  /// Ticks a checklist step on or off.
  Future<void> setStepDone(Subtask step, bool done) async {
    await _ref.read(subtaskRepositoryProvider).setDone(step, done);
    _ref.invalidate(subtasksProvider);
  }

  Future<void> toggleDone(Task task) async {
    await _repo.setStatus(
      task,
      task.isDone ? TaskStatus.pending : TaskStatus.done,
    );
    _refresh();
  }

  Future<void> delete(Task task) async {
    await _repo.delete(task);
    _refresh();
  }

  void _refresh() {
    _ref.invalidate(tasksProvider);
    _ref.invalidate(subtasksProvider);
    _ref.invalidate(homeDataProvider);
  }
}
