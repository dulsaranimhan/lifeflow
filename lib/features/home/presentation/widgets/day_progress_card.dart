import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../domain/day_progress.dart';

/// "Today" ring (tasks done / tasks for today) and the days-in-a-row streak.
class DayProgressCard extends StatelessWidget {
  const DayProgressCard({
    super.key,
    required this.progress,
    required this.streak,
  });

  final DayProgress progress;
  final int streak;

  String get _headline {
    if (progress.total == 0) return 'Nothing due today';
    if (progress.allDone) return 'All done for today 🎉';
    final left = progress.total - progress.done;
    return '$left ${left == 1 ? 'task' : 'tasks'} left today';
  }

  String get _streakText {
    if (streak == 0) return 'Finish a task to start a streak';
    return '$streak-day streak 🔥';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SoftCard(
      key: const Key('day_progress_card'),
      child: Row(
        children: [
          Semantics(
            label: '${progress.done} of ${progress.total} tasks done today',
            child: SizedBox.square(
              dimension: 72,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: progress.fraction,
                    strokeWidth: 8,
                    strokeCap: StrokeCap.round,
                    backgroundColor: AppColors.field,
                    color: AppColors.progress,
                  ),
                  Center(
                    child: ExcludeSemantics(
                      child: Text(
                        '${progress.done}/${progress.total}',
                        key: const Key('day_progress_count'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TODAY',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(_headline, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  _streakText,
                  key: const Key('day_streak'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
