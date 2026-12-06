import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/soft_card.dart';
import '../../events/data/event_providers.dart';
import '../../focus/data/focus_providers.dart';
import '../../recommendation/engine/reason_text.dart';
import '../../tasks/data/task_providers.dart';
import '../data/insights_providers.dart';
import '../domain/week_insights.dart';
import 'widgets/day_bar_chart.dart';

const _dayNames = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

/// Insights tab: how the week went.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final week = ref.watch(insightsWeekProvider);
    final insights = ref.watch(weekInsightsProvider(week));
    final isThisWeek = week == startOfWeek(DateTime.now());

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(tasksProvider);
            ref.invalidate(weekEventsProvider(week));
            ref.invalidate(weekFocusProvider(week));
            await ref.read(weekInsightsProvider(week).future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            children: [
              const AppTopBar(),
              const SizedBox(height: 28),
              Text('Insights', style: theme.textTheme.headlineLarge),
              const SizedBox(height: 6),
              Text(
                'Small wins add up. Here is your week.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.muted,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 20),
              _WeekPicker(week: week, isThisWeek: isThisWeek),
              const SizedBox(height: 20),
              ...switch (insights) {
                AsyncData(:final value) => _content(context, value, isThisWeek),
                AsyncError() => [
                  _Message(
                    "Couldn't load your insights. Pull down to try again.",
                  ),
                ],
                _ => [
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WeekInsights data,
    bool isThisWeek,
  ) {
    final today = isThisWeek ? DateTime.now().weekday % 7 : null;
    final onTime = data.onTimePercent;
    final busiest = data.busiestDay;
    return [
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.45,
        children: [
          _StatTile(
            key: const Key('stat_done'),
            emoji: '✅',
            value: '${data.tasksDone}',
            label: data.tasksDone == 1 ? 'task done' : 'tasks done',
          ),
          _StatTile(
            key: const Key('stat_on_time'),
            emoji: '⏱️',
            value: onTime == null ? '–' : '$onTime%',
            label: onTime == null ? 'no deadlines yet' : 'done on time',
          ),
          _StatTile(
            key: const Key('stat_focus'),
            emoji: '🎯',
            value: formatMinutes(data.focusMinutes),
            label: 'focus time',
          ),
          _StatTile(
            key: const Key('stat_busiest'),
            emoji: '📅',
            value: busiest == null ? '–' : _dayNames[busiest].substring(0, 3),
            label: busiest == null ? 'a quiet week' : 'busiest day',
          ),
        ],
      ),
      const SizedBox(height: 16),
      _ChartCard(
        title: 'Tasks done',
        empty: data.tasksDone == 0,
        emptyText: 'Tick off a task and it will show up here.',
        child: DayBarChart(values: data.doneByDay, unit: 'tasks', today: today),
      ),
      const SizedBox(height: 16),
      _ChartCard(
        title: 'Focus minutes',
        empty: data.focusMinutes == 0,
        emptyText: 'Press Start Now on a recommendation to use the timer.',
        child: DayBarChart(values: data.focusByDay, unit: 'min', today: today),
      ),
    ];
  }
}

class _WeekPicker extends ConsumerWidget {
  const _WeekPicker({required this.week, required this.isThisWeek});

  final DateTime week;
  final bool isThisWeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(insightsWeekProvider.notifier);
    final end = DateTime(week.year, week.month, week.day + 6);
    final range = week.month == end.month
        ? '${week.day}–${DateFormat('d MMM').format(end)}'
        : '${DateFormat('d MMM').format(week)} – '
              '${DateFormat('d MMM').format(end)}';
    return Container(
      decoration: const ShapeDecoration(
        color: AppColors.field,
        shape: StadiumBorder(),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous week',
            onPressed: notifier.previous,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: GestureDetector(
              onTap: notifier.thisWeek,
              child: Column(
                children: [
                  Text(
                    isThisWeek ? 'This week' : range,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (isThisWeek)
                    Text(
                      range,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next week',
            onPressed: isThisWeek ? null : notifier.next,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.emoji,
    required this.value,
    required this.label,
  });

  final String emoji;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: theme.textTheme.headlineMedium),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.empty,
    required this.emptyText,
    required this.child,
  });

  final String title;
  final bool empty;
  final String emptyText;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 16),
          if (empty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                emptyText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            )
          else
            child,
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(color: AppColors.muted),
      ),
    );
  }
}
