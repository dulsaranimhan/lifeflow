import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/models/subtask.dart';
import 'package:lifeflow/features/tasks/presentation/widgets/subtask_editor.dart';

void main() {
  testWidgets('add, tick and remove steps', (tester) async {
    var steps = <Subtask>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SubtaskEditor(
              steps: steps,
              onChanged: (next) => setState(() => steps = next),
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('step_input')), 'Outline');
    await tester.tap(find.byKey(const Key('step_add')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('step_input')), 'Draft');
    await tester.tap(find.byKey(const Key('step_add')));
    await tester.pump();
    expect(steps.map((s) => s.title), ['Outline', 'Draft']);

    await tester.tap(find.byKey(const Key('step_check_0')));
    await tester.pump();
    expect(steps.first.done, isTrue);
    expect(find.text('1 of 2 done'), findsOneWidget);

    await tester.tap(find.byKey(const Key('step_remove_1')));
    await tester.pump();
    expect(steps.map((s) => s.title), ['Outline']);
  });

  testWidgets('blank step is not added', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubtaskEditor(steps: const [], onChanged: (_) => calls++),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('step_input')), '   ');
    await tester.tap(find.byKey(const Key('step_add')));
    expect(calls, 0);
  });
}
