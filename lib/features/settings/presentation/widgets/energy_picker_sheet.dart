import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../recommendation/engine/energy.dart';

const _options = [
  (EnergyType.morning, '🌅', 'Sharpest from 6 AM to noon'),
  (EnergyType.night, '🌙', 'Sharpest from 6 PM to 2 AM'),
  (EnergyType.balanced, '⚖️', 'About the same all day'),
];

/// Bottom sheet to choose morning person, night owl or balanced.
Future<EnergyType?> showEnergyPicker(
  BuildContext context, {
  required EnergyType current,
}) {
  return showModalBottomSheet<EnergyType>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (context) {
      var selected = current;
      final theme = Theme.of(context);
      return StatefulBuilder(
        builder: (context, setState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Energy & focus', style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'LifeFlow suggests important tasks when your energy is '
                  'high and lighter ones when it is low.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 16),
                for (final (type, emoji, hint) in _options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: selected == type
                          ? AppColors.yellowTint
                          : AppColors.field,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: selected == type
                              ? AppColors.yellow
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: ListTile(
                        key: Key('energy_${type.name}'),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        leading: Text(
                          emoji,
                          style: const TextStyle(fontSize: 24),
                        ),
                        title: Text(energyTypeLabel(type)),
                        subtitle: Text(hint),
                        trailing: selected == type
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.ink,
                              )
                            : null,
                        onTap: () => setState(() => selected = type),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('energy_save'),
                  onPressed: () => Navigator.pop(context, selected),
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
