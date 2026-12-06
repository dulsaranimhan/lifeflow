import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeflow/core/models/task.dart';
import 'package:lifeflow/core/theme/app_theme.dart';
import 'package:lifeflow/features/focus/data/focus_providers.dart';
import 'package:lifeflow/features/focus/presentation/focus_timer_screen.dart';
import 'package:lifeflow/features/tasks/data/task_providers.dart';

class _FakeFocus implements FocusActions {
  final saved = <int>[];

  @override
  Future<void> save({
    required DateTime startedAt,
    required int minutes,
    String? taskId,
  }) async {
    if (minutes >= 1) saved.add(minutes);
  }
}

class _FakeTasks implements TaskActions {
  final done = <String>[];

  @override
  Future<void> toggleDone(Task task) async => done.add(task.id!);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _task = Task(id: 't1', title: 'Finish lab report');

void main() {
  late DateTime now;
  late _FakeFocus focus;
  late _FakeTasks tasks;

  setUp(() {
    now = DateTime(2026, 12, 7, 9);
    focus = _FakeFocus();
    tasks = _FakeTasks();
  });

  Future<void> open(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/focus'),
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(
          path: '/focus',
          builder: (context, state) =>
              FocusTimerScreen(task: _task, clock: () => now),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          focusActionsProvider.overrideWithValue(focus),
          taskActionsProvider.overrideWithValue(tasks),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> advance(WidgetTester tester, Duration by) async {
    now = now.add(by);
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('counts down and can pause', (tester) async {
    await open(tester);
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Finish lab report'), findsOneWidget);

    await advance(tester, const Duration(minutes: 10));
    expect(find.text('15:00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('focus_pause')));
    await advance(tester, const Duration(minutes: 5));
    expect(find.text('15:00'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
  });

  testWidgets('a full block is saved and asks if the task is done', (
    tester,
  ) async {
    await open(tester);
    await advance(tester, const Duration(minutes: 25));
    await tester.pumpAndSettle();

    expect(focus.saved, [25]);
    expect(find.text('Is “Finish lab report” done?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('focus_done')));
    await tester.pumpAndSettle();
    expect(tasks.done, ['t1']);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('"not yet" starts a 5 minute break', (tester) async {
    await open(tester);
    await advance(tester, const Duration(minutes: 25));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('focus_not_yet')));
    await tester.pumpAndSettle();

    expect(find.text('Break time'), findsOneWidget);
    expect(find.text('05:00'), findsOneWidget);
    expect(tasks.done, isEmpty);
  });

  testWidgets('stopping early saves the minutes so far', (tester) async {
    await open(tester);
    await advance(tester, const Duration(minutes: 12, seconds: 30));
    await tester.tap(find.byTooltip('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('12 min of focus will be saved.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('focus_stop_confirm')));
    await tester.pumpAndSettle();
    expect(focus.saved, [12]);
    expect(find.text('open'), findsOneWidget);
  });
}
