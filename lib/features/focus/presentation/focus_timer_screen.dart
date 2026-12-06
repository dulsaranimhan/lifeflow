import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/task.dart';
import '../../../core/theme/app_colors.dart';
import '../../tasks/data/task_providers.dart';
import '../data/focus_providers.dart';
import '../domain/pomodoro.dart';

/// 25/5 focus timer for one task, opened from "Start Now".
class FocusTimerScreen extends ConsumerStatefulWidget {
  const FocusTimerScreen({super.key, required this.task, this.clock});

  final Task task;

  /// For tests.
  final DateTime Function()? clock;

  @override
  ConsumerState<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends ConsumerState<FocusTimerScreen> {
  late Pomodoro _timer;
  Timer? _ticker;
  bool _asking = false;
  int _blocksDone = 0;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _timer = Pomodoro.ready().start(_now());
    _startTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
  }

  void _tick() {
    if (!mounted || _asking) return;
    final now = _now();
    if (_timer.isFinished(now)) {
      _phaseFinished(now);
    } else {
      setState(() {});
    }
  }

  Future<void> _phaseFinished(DateTime now) async {
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
    if (_timer.phase == PomodoroPhase.rest) {
      setState(() => _timer = _timer.next(now));
      return;
    }
    // A full focus block is done.
    final started = _timer.phaseStartedAt ?? now;
    _blocksDone++;
    setState(() => _timer = _timer.next(now));
    await _saveFocus(started, _timer.focusLength.inMinutes);
    if (mounted) await _askDone();
  }

  Future<void> _saveFocus(DateTime startedAt, int minutes) async {
    try {
      await ref
          .read(focusActionsProvider)
          .save(startedAt: startedAt, minutes: minutes, taskId: widget.task.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't save your focus time.")),
        );
      }
    }
  }

  /// Saves the minutes of an unfinished focus block.
  Future<void> _savePartial() async {
    final now = _now();
    final minutes = _timer.focusedMinutes(now);
    if (minutes > 0) {
      await _saveFocus(_timer.phaseStartedAt ?? now, minutes);
    }
  }

  Future<void> _askDone() async {
    setState(() => _asking = true);
    final done = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Nice work! 🎉'),
        content: Text('Is “${widget.task.title}” done?'),
        actions: [
          TextButton(
            key: const Key('focus_not_yet'),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not yet, take a break'),
          ),
          FilledButton(
            key: const Key('focus_done'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Yes, it's done"),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => _asking = false);
    if (done ?? false) await _finishTask();
  }

  Future<void> _finishTask() async {
    try {
      if (!widget.task.isDone) {
        await ref.read(taskActionsProvider).toggleDone(widget.task);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('“${widget.task.title}” marked as done.')),
      );
      context.pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't update the task.")),
        );
      }
    }
  }

  Future<void> _doneEarly() async {
    _ticker?.cancel();
    await _savePartial();
    if (mounted) await _finishTask();
  }

  Future<bool> _confirmStop() async {
    final minutes = _timer.focusedMinutes(_now());
    final stop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop focusing?'),
        content: Text(
          minutes > 0
              ? '$minutes min of focus will be saved.'
              : 'Less than a minute so far, so nothing will be saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep going'),
          ),
          TextButton(
            key: const Key('focus_stop_confirm'),
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Stop'),
          ),
        ],
      ),
    );
    if (stop ?? false) {
      _ticker?.cancel();
      await _savePartial();
      return true;
    }
    return false;
  }

  Future<void> _stop() async {
    if (await _confirmStop() && mounted) context.pop();
  }

  void _togglePause() {
    final now = _now();
    setState(() {
      _timer = _timer.isRunning ? _timer.pause(now) : _timer.start(now);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = _now();
    final focus = _timer.phase == PomodoroPhase.focus;
    final color = focus ? AppColors.yellow : AppColors.calm;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmStop() && context.mounted) context.pop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton.filledTonal(
                    tooltip: 'Stop',
                    onPressed: _stop,
                    icon: const Icon(Icons.close),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  focus ? 'Focus time' : 'Break time',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  focus
                      ? widget.task.title
                      : 'Stand up, stretch, drink some water 💧',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.muted,
                    fontSize: 17,
                  ),
                ),
                const Spacer(),
                Center(
                  child: SizedBox.square(
                    dimension: 260,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: _timer.progress(now),
                          strokeWidth: 14,
                          strokeCap: StrokeCap.round,
                          backgroundColor: AppColors.field,
                          color: color,
                        ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatCountdown(_timer.remaining(now)),
                                key: const Key('focus_countdown'),
                                style: theme.textTheme.displayMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (_blocksDone > 0)
                                Text(
                                  '$_blocksDone × 25 min done',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  key: const Key('focus_pause'),
                  onPressed: _togglePause,
                  icon: Icon(_timer.isRunning ? Icons.pause : Icons.play_arrow),
                  label: Text(
                    _timer.isRunning
                        ? 'Pause'
                        : _timer.hasStarted
                        ? 'Resume'
                        : 'Start next focus',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('focus_finish'),
                  onPressed: _doneEarly,
                  icon: const Icon(Icons.check),
                  label: const Text('I finished the task'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
