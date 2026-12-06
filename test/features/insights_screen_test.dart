import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/theme/app_theme.dart';
import 'package:lifeflow/features/auth/data/auth_providers.dart';
import 'package:lifeflow/features/insights/data/insights_providers.dart';
import 'package:lifeflow/features/insights/domain/week_insights.dart';
import 'package:lifeflow/features/insights/presentation/insights_screen.dart';

Widget _wrap(WeekInsights data) => ProviderScope(
  overrides: [
    currentUserProvider.overrideWithValue(null),
    weekInsightsProvider.overrideWith((ref, week) async => data),
  ],
  child: MaterialApp(theme: AppTheme.light, home: const InsightsScreen()),
);

void main() {
  testWidgets('shows the week numbers and charts', (tester) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(
        WeekInsights(
          weekStart: DateTime(2026, 12, 6),
          doneByDay: const [0, 2, 1, 0, 0, 0, 0],
          focusByDay: const [0, 50, 25, 0, 0, 0, 0],
          busyByDay: const [0, 1, 4, 0, 0, 0, 0],
          onTimeCount: 2,
          withDeadlineCount: 3,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('67%'), findsOneWidget);
    expect(find.text('1h 15m'), findsOneWidget);
    expect(find.text('Tue'), findsOneWidget);
    expect(find.text('Tasks done'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Focus minutes'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Focus minutes'), findsOneWidget);
  });

  testWidgets('an empty week explains what to do', (tester) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(
        WeekInsights(
          weekStart: DateTime(2026, 12, 6),
          doneByDay: List.filled(7, 0),
          focusByDay: List.filled(7, 0),
          busyByDay: List.filled(7, 0),
          onTimeCount: 0,
          withDeadlineCount: 0,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('no deadlines yet'), findsOneWidget);
    expect(find.text('a quiet week'), findsOneWidget);
    expect(
      find.text('Tick off a task and it will show up here.'),
      findsOneWidget,
    );
  });
}
