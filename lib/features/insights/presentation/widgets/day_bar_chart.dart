import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Bar colour for charts: a darker amber that still reads on the light
/// card (the brand yellow is too pale for thin marks).
const chartBar = AppColors.progress;

const _days = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
const _dayNames = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

/// Seven thin bars, Sunday to Saturday, with the value above each bar that
/// is not zero. Tapping (or long-pressing) a bar shows a tooltip.
class DayBarChart extends StatelessWidget {
  const DayBarChart({
    super.key,
    required this.values,
    required this.unit,
    this.today,
    this.height = 140,
  });

  final List<int> values;

  /// Used in tooltips, e.g. "tasks" or "min".
  final String unit;

  /// Index of today, drawn with a bold day letter.
  final int? today;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = values.fold(0, (a, b) => b > a ? b : a);
    final labelStyle = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.muted,
    );

    return Semantics(
      label: [for (var i = 0; i < 7; i++) '${_dayNames[i]} ${values[i]} $unit']
          .join(', '),
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Tooltip(
                  message: '${_dayNames[i]}: ${values[i]} $unit',
                  triggerMode: TooltipTriggerMode.tap,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (values[i] > 0)
                        Text(
                          '${values[i]}',
                          style: theme.textTheme.labelMedium,
                        ),
                      const SizedBox(height: 4),
                      // Bar, anchored to the baseline.
                      Container(
                        width: 14,
                        height: max == 0 ? 0 : (height - 48) * values[i] / max,
                        decoration: const BoxDecoration(
                          color: chartBar,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ),
                      Container(height: 1, color: AppColors.divider),
                      const SizedBox(height: 6),
                      Text(
                        _days[i],
                        style: i == today
                            ? labelStyle?.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w700,
                              )
                            : labelStyle,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
