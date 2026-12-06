import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/models/event.dart';
import 'package:lifeflow/core/theme/app_theme.dart';
import 'package:lifeflow/features/events/presentation/event_form_screen.dart';

Widget _wrap(Widget child) => ProviderScope(
  child: MaterialApp(theme: AppTheme.light, home: child),
);

Future<void> _tapSave(WidgetTester tester) async {
  final save = find.byKey(const Key('event_save'));
  await tester.scrollUntilVisible(
    save,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(save);
  await tester.pump();
}

void main() {
  testWidgets('title is required', (tester) async {
    await tester.pumpWidget(_wrap(const EventFormScreen()));
    await _tapSave(tester);
    expect(find.text('Please enter an event title'), findsOneWidget);
  });

  testWidgets('end time must be after start time', (tester) async {
    final event = Event(
      id: 'e1',
      title: 'Lecture',
      startTime: DateTime(2026, 11, 12, 10),
      endTime: DateTime(2026, 11, 12, 9),
    );
    await tester.pumpWidget(_wrap(EventFormScreen(event: event)));
    expect(find.text('Edit Event'), findsOneWidget);
    await _tapSave(tester);
    expect(find.text('End time must be after start'), findsOneWidget);
  });

  testWidgets('travel switch appears once a location is entered', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const EventFormScreen()));
    expect(find.text('Plan travel time'), findsNothing);
    await tester.enterText(find.byKey(const Key('event_location')), 'Library');
    await tester.pump();
    expect(find.text('Plan travel time'), findsOneWidget);
  });

  testWidgets('a saved map pin shows and can be removed', (tester) async {
    final event = Event(
      id: 'e1',
      title: 'Lecture',
      startTime: DateTime(2026, 11, 12, 10),
      endTime: DateTime(2026, 11, 12, 11),
      locationName: 'Faculty of Science',
      lat: 5.9381,
      lng: 80.5761,
      considerTravel: true,
    );
    await tester.pumpWidget(_wrap(EventFormScreen(event: event)));
    expect(find.text('Pinned on map'), findsOneWidget);
    expect(find.text('Tell me when to leave'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('event_remove_pin')));
    await tester.tap(find.byKey(const Key('event_remove_pin')));
    await tester.pump();
    expect(find.text('Pinned on map'), findsNothing);
    expect(find.text('Pin it on the map for real travel time'), findsOneWidget);
  });

  testWidgets('weekly repeat shows the until row', (tester) async {
    await tester.pumpWidget(_wrap(const EventFormScreen()));
    final repeat = find.byKey(const Key('event_repeat'));
    await tester.ensureVisible(repeat);
    expect(find.text('Until'), findsNothing);
    await tester.tap(repeat);
    await tester.pump();
    expect(find.text('Until'), findsOneWidget);
    expect(find.text('No end date'), findsOneWidget);
    expect(find.textContaining('Every '), findsOneWidget);
  });

  testWidgets('editing a weekly copy starts from the first week', (
    tester,
  ) async {
    final copy = Event(
      id: 'lec',
      title: 'Lecture',
      startTime: DateTime(2026, 12, 7, 10),
      endTime: DateTime(2026, 12, 7, 12),
      repeatWeekly: true,
      seriesStart: DateTime(2026, 11, 2, 10),
    );
    await tester.pumpWidget(_wrap(EventFormScreen(event: copy)));
    expect(find.text('Mon, 2 Nov 2026'), findsOneWidget);
    expect(
      find.text('Changes apply to every week of this event.'),
      findsOneWidget,
    );
  });
}
