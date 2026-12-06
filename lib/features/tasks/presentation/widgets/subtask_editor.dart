import 'package:flutter/material.dart';

import '../../../../core/models/subtask.dart';
import '../../../../core/theme/app_colors.dart';

/// Checklist steps on Add/Edit Task: tick, add and remove steps.
class SubtaskEditor extends StatefulWidget {
  const SubtaskEditor({
    super.key,
    required this.steps,
    required this.onChanged,
  });

  final List<Subtask> steps;
  final ValueChanged<List<Subtask>> onChanged;

  @override
  State<SubtaskEditor> createState() => _SubtaskEditorState();
}

class _SubtaskEditorState extends State<SubtaskEditor> {
  final _input = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    final title = _input.text.trim();
    if (title.isEmpty) return;
    widget.onChanged([...widget.steps, Subtask(title: title)]);
    _input.clear();
    _focus.requestFocus();
  }

  void _toggle(int i, bool done) {
    final steps = [...widget.steps];
    steps[i] = steps[i].copyWith(done: done);
    widget.onChanged(steps);
  }

  void _remove(int i) {
    widget.onChanged([...widget.steps]..removeAt(i));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final steps = widget.steps;
    final progress = subtaskProgress(steps);
    final done = steps.where((s) => s.done).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (progress != null) ...[
          SubtaskProgressBar(value: progress),
          const SizedBox(height: 6),
          Text(
            '$done of ${steps.length} done',
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 4),
        ],
        for (var i = 0; i < steps.length; i++)
          Row(
            children: [
              Checkbox(
                key: Key('step_check_$i'),
                value: steps[i].done,
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                onChanged: (v) => _toggle(i, v ?? false),
              ),
              Expanded(
                child: Text(
                  steps[i].title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    decoration: steps[i].done
                        ? TextDecoration.lineThrough
                        : null,
                    color: steps[i].done ? AppColors.muted : AppColors.ink,
                  ),
                ),
              ),
              IconButton(
                key: Key('step_remove_$i'),
                tooltip: 'Remove step',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, size: 18, color: AppColors.muted),
                onPressed: () => _remove(i),
              ),
            ],
          ),
        TextField(
          key: const Key('step_input'),
          controller: _input,
          focusNode: _focus,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          maxLength: 200,
          onSubmitted: (_) => _add(),
          decoration: InputDecoration(
            hintText: 'Add a step...',
            counterText: '',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
              borderSide: BorderSide.none,
            ),
            suffixIcon: IconButton(
              key: const Key('step_add'),
              tooltip: 'Add step',
              icon: const Icon(Icons.add),
              onPressed: _add,
            ),
          ),
        ),
      ],
    );
  }
}

/// Thin rounded progress bar for checklist steps.
class SubtaskProgressBar extends StatelessWidget {
  const SubtaskProgressBar({super.key, required this.value, this.height = 6});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value,
        minHeight: height,
        backgroundColor: AppColors.field,
        color: AppColors.check,
      ),
    );
  }
}
