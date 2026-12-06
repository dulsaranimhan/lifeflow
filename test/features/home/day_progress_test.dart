import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/models/task.dart';
import 'package:lifeflow/features/home/domain/day_progress.dart';
import 'package:lifeflow/features/home/presentation/widgets/day_progress_card.dart';

void main() {
  final now = DateTime(2026, 12, 6, 15);

  group('todayProgress', () {
    test('counts done today plus tasks still due by tonight', () {
      final p = todayProgress(
        pending: [
          Task(title: 'Due tonight', deadline: DateTime(2026, 12, 6, 23)),
          Task(title: 'Overdue', deadline: DateTime(2026, 12, 4)),
          Task(title: 'Next week', deadline: DateTime(2026, 12, 13)),
          const Task(title: 'No deadline'),
        ],
        completedAt: [DateTime(2026, 12, 6, 9), DateTime(2026, 12, 5, 20)],
        now: now,
      );
      expect((p.done, p.total), (1, 3));
      expect(p.fraction, closeTo(1 / 3, 1e-9));
      expect(p.allDone, isFalse);
    });

    test('empty day', () {
      final p = todayProgress(
        pending: const [],
        completedAt: const [],
        now: now,
      );
      expect((p.done, p.total, p.fraction, p.allDone), (0, 0, 0.0, false));
    });
  });

  group('currentStreak', () {
    test('counts days in a row up to today', () {
      final done = [
        DateTime(2026, 12, 6, 8),
        DateTime(2026, 12, 6, 10),
        DateTime(2026, 12, 5, 22),
        DateTime(2026, 12, 4, 7),
        DateTime(2026, 12, 2, 7), // gap on the 3rd
      ];
      expect(currentStreak(done, now), 3);
    });

    test('yesterday keeps the streak until today is over', () {
      expect(
        currentStreak([DateTime(2026, 12, 5), DateTime(2026, 12, 4)], now),
        2,
      );
    });

    test('broken streak is 0', () {
      expect(currentStreak([DateTime(2026, 12, 3)], now), 0);
      expect(currentStreak(const [], now), 0);
    });

    test('works across a month change', () {
      expect(
        currentStreak([
          DateTime(2026, 12, 1),
          DateTime(2026, 11, 30),
        ], DateTime(2026, 12, 1, 9)),
        2,
      );
    });
  });

  testWidgets('card shows the ring count and streak', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DayProgressCard(
            progress: DayProgress(done: 2, total: 5),
            streak: 4,
          ),
        ),
      ),
    );
    expect(find.text('2/5'), findsOneWidget);
    expect(find.text('3 tasks left today'), findsOneWidget);
    expect(find.text('4-day streak 🔥'), findsOneWidget);
  });

  testWidgets('card when everything is done', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DayProgressCard(
            progress: DayProgress(done: 3, total: 3),
            streak: 0,
          ),
        ),
      ),
    );
    expect(find.text('All done for today 🎉'), findsOneWidget);
    expect(find.text('Finish a task to start a streak'), findsOneWidget);
  });
}
