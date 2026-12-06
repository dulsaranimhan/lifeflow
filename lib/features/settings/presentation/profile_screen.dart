import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/soft_card.dart';
import '../../../core/widgets/square_back_button.dart';
import '../../auth/data/auth_providers.dart';
import '../data/profile_providers.dart';
import '../../recommendation/engine/energy.dart';
import 'widgets/energy_picker_sheet.dart';
import 'widgets/minutes_picker_sheet.dart';

/// 10 – Profile and settings (S08).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authRepositoryProvider).signOut();
      // The router redirects to the Welcome screen once signed out.
    } catch (_) {
      if (context.mounted) {
        _snack(context, 'Could not log out. Please try again.');
      }
    }
  }

  static void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editReminders(BuildContext context, WidgetRef ref) async {
    final profile = await ref.read(profileProvider.future);
    if (profile == null || !context.mounted) return;
    final minutes = await showMinutesPicker(
      context,
      title: 'Notifications',
      description: 'How long before a task is due should LifeFlow remind you?',
      options: const [5, 10, 15, 30, 60],
      current: profile.reminderLeadMin,
    );
    if (minutes == null || !context.mounted) return;
    await _save(
      context,
      ref,
      () => ref
          .read(profileActionsProvider)
          .save(profile.copyWith(reminderLeadMin: minutes)),
      'Reminders will come $minutes min before tasks are due.',
    );
  }

  Future<void> _editTravel(BuildContext context, WidgetRef ref) async {
    final profile = await ref.read(profileProvider.future);
    if (profile == null || !context.mounted) return;
    final minutes = await showMinutesPicker(
      context,
      title: 'Travel preferences',
      description:
          'Extra buffer added on top of travel time when working out '
          'when you should leave.',
      options: const [0, 5, 10, 15, 20, 30],
      current: profile.travelBufferMin,
    );
    if (minutes == null || !context.mounted) return;
    await _save(
      context,
      ref,
      () => ref
          .read(profileActionsProvider)
          .save(profile.copyWith(travelBufferMin: minutes)),
      'Travel buffer set to $minutes min.',
    );
  }

  Future<void> _editEnergy(BuildContext context, WidgetRef ref) async {
    final profile = await ref.read(profileProvider.future);
    if (profile == null || !context.mounted) return;
    final type = await showEnergyPicker(context, current: profile.energyType);
    if (type == null || !context.mounted) return;
    await _save(
      context,
      ref,
      () => ref
          .read(profileActionsProvider)
          .save(profile.copyWith(energyType: type)),
      switch (type) {
        EnergyType.morning => 'Got it! Big tasks go in your mornings.',
        EnergyType.night => 'Got it! Big tasks go in your evenings.',
        EnergyType.balanced => 'Got it! Tasks are ordered by deadline.',
      },
    );
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
    String done,
  ) async {
    try {
      await action();
      if (context.mounted) _snack(context, done);
    } catch (_) {
      if (context.mounted) {
        _snack(context, "Couldn't save your settings. Please try again.");
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(profileProvider).value;
    final name = (profile?.name.isNotEmpty ?? false)
        ? profile!.name.trim()
        : (user?.userMetadata?['name'] as String?)?.trim() ?? '';

    void soon(String what) => _snack(context, '$what is coming soon');

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          children: [
            const PageHeader(title: 'Profile'),
            const SizedBox(height: 28),
            Center(child: _ProfileAvatar(name: name)),
            const SizedBox(height: 18),
            Text(
              name.isEmpty ? 'LifeFlow user' : name,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              user?.email ?? '',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 28),
            _SettingsTile(
              icon: Icons.notifications_none_rounded,
              title: 'Notifications',
              subtitle: profile == null
                  ? 'Manage reminders and alerts'
                  : 'Remind me ${profile.reminderLeadMin} min before tasks',
              onTap: () => _editReminders(context, ref),
            ),
            _SettingsTile(
              icon: Icons.schedule_rounded,
              title: 'Working hours',
              subtitle: 'Set your availability',
              onTap: () => soon('Working hours'),
            ),
            _SettingsTile(
              icon: Icons.directions_walk_rounded,
              title: 'Travel preferences',
              subtitle: profile == null
                  ? 'Buffer time before events'
                  : '${profile.travelBufferMin} min buffer before events',
              onTap: () => _editTravel(context, ref),
            ),
            _SettingsTile(
              icon: Icons.eco_outlined,
              title: 'Energy & focus',
              subtitle: profile == null
                  ? 'Personalize your work style'
                  : energyTypeLabel(profile.energyType),
              onTap: () => _editEnergy(context, ref),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _signOut(context, ref),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initials = UserAvatarButton.initialsOf(name);
    return SizedBox(
      width: 140,
      height: 140,
      child: Stack(
        children: [
          CircleAvatar(
            radius: 70,
            backgroundColor: AppColors.iconBox,
            foregroundColor: AppColors.ink,
            child: initials.isEmpty
                ? const Icon(Icons.person_outline, size: 56)
                : Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppColors.yellow,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.edit_outlined, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SoftCard(
        onTap: onTap,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            IconBox(
              size: 60,
              color: AppColors.yellowTint,
              child: Icon(icon, size: 28, color: AppColors.ink),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.ink),
          ],
        ),
      ),
    );
  }
}
