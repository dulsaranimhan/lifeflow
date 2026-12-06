import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/models/profile.dart';
import 'package:lifeflow/core/models/task.dart';
import 'package:lifeflow/features/recommendation/engine/energy.dart';
import 'package:lifeflow/features/recommendation/engine/recommendation_engine.dart';
import 'package:lifeflow/features/recommendation/engine/task_ranking.dart';

void main() {
  DateTime at(int hour) => DateTime(2026, 12, 7, hour);

  group('energyAt', () {
    test('morning person', () {
      expect(energyAt(EnergyType.morning, at(8)), EnergyLevel.high);
      expect(energyAt(EnergyType.morning, at(14)), EnergyLevel.medium);
      expect(energyAt(EnergyType.morning, at(21)), EnergyLevel.low);
      expect(energyAt(EnergyType.morning, at(4)), EnergyLevel.low);
    });

    test('night owl', () {
      expect(energyAt(EnergyType.night, at(21)), EnergyLevel.high);
      expect(energyAt(EnergyType.night, at(1)), EnergyLevel.high);
      expect(energyAt(EnergyType.night, at(15)), EnergyLevel.medium);
      expect(energyAt(EnergyType.night, at(8)), EnergyLevel.low);
    });

    test('balanced is always medium', () {
      for (final h in [3, 9, 15, 22]) {
        expect(energyAt(EnergyType.balanced, at(h)), EnergyLevel.medium);
      }
    });
  });

  group('rankTasksForEnergy', () {
    final now = at(9);
    final essay = Task(
      id: 'essay',
      title: 'Essay',
      priority: TaskPriority.high,
      durationMin: 90,
      deadline: now.add(const Duration(days: 4)),
    );
    final email = Task(
      id: 'email',
      title: 'Reply to email',
      priority: TaskPriority.low,
      durationMin: 15,
      deadline: now.add(const Duration(days: 2)),
    );
    final urgent = Task(
      id: 'urgent',
      title: 'Lab sheet',
      priority: TaskPriority.medium,
      durationMin: 60,
      deadline: now.add(const Duration(hours: 5)),
    );

    List<String?> order(EnergyLevel energy) => rankTasksForEnergy(
      [essay, email, urgent],
      now: now,
      energy: energy,
    ).map((t) => t.id).toList();

    test('medium energy keeps the usual deadline order', () {
      expect(order(EnergyLevel.medium), ['urgent', 'email', 'essay']);
    });

    test('high energy puts important work first after urgent tasks', () {
      expect(order(EnergyLevel.high), ['urgent', 'essay', 'email']);
    });

    test('low energy puts light tasks first after urgent tasks', () {
      expect(order(EnergyLevel.low), ['urgent', 'email', 'essay']);
    });

    test('isUrgent covers overdue and the next 24 hours', () {
      expect(isUrgent(urgent, now), isTrue);
      expect(isUrgent(essay, now), isFalse);
      expect(isUrgent(const Task(title: 'No deadline'), now), isFalse);
    });
  });

  test('engine explains a high-energy pick', () {
    final now = at(9);
    final result = recommend(
      now: now,
      tasks: [
        Task(
          id: 'email',
          title: 'Reply to email',
          priority: TaskPriority.low,
          durationMin: 15,
          deadline: now.add(const Duration(days: 2)),
        ),
        Task(
          id: 'essay',
          title: 'Essay',
          priority: TaskPriority.high,
          durationMin: 90,
          deadline: now.add(const Duration(days: 4)),
        ),
      ],
      energy: EnergyLevel.high,
    );
    expect(result.task?.id, 'essay');
    expect(result.energyNote, contains('high-energy'));
  });

  test('no energy note for an urgent pick', () {
    final now = at(22);
    final result = recommend(
      now: now,
      tasks: [
        Task(
          id: 'urgent',
          title: 'Lab sheet',
          durationMin: 10,
          deadline: now.add(const Duration(hours: 2)),
        ),
      ],
      energy: EnergyLevel.low,
    );
    expect(result.task?.id, 'urgent');
    expect(result.energyNote, isNull);
  });

  test('profile reads and writes energy_type', () {
    final p = Profile.fromMap({
      'id': 'u1',
      'name': 'A',
      'energy_type': 'night',
    });
    expect(p.energyType, EnergyType.night);
    expect(p.toMap()['energy_type'], 'night');
    expect(
      Profile.fromMap({'id': 'u1', 'name': 'A'}).energyType,
      EnergyType.balanced,
    );
  });
}
