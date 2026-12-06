import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/geo/geo_point.dart';
import '../../../core/models/event.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/square_back_button.dart';
import '../../../services/place_search_service.dart';
import '../../auth/presentation/auth_form_helpers.dart';
import '../data/event_providers.dart';

const reminderOptions = [5, 10, 15, 30];

/// 07 – Add Event. Also used to edit an existing [event].
class EventFormScreen extends ConsumerStatefulWidget {
  const EventFormScreen({super.key, this.event, this.initialDate});

  final Event? event;

  /// Day pre-selected when adding from the Calendar.
  final DateTime? initialDate;

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _notes;
  late DateTime _date;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late int _reminder;
  late bool _considerTravel;
  late bool _repeatWeekly;
  DateTime? _repeatUntil;
  String? _untilError;
  bool _saving = false;
  String? _timeError;

  /// Map point for the location, set with the map picker.
  GeoPoint? _point;

  bool get _editing => widget.event != null;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _title = TextEditingController(text: e?.title ?? '');
    _location = TextEditingController(text: e?.locationName ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _location.addListener(() => setState(() {}));
    if (e != null && e.lat != null && e.lng != null) {
      _point = GeoPoint(e.lat!, e.lng!);
    }
    if (e != null) {
      // A weekly copy edits the whole series, starting from its first day.
      final first = e.seriesStart ?? e.startTime;
      _date = DateTime(first.year, first.month, first.day);
      _start = TimeOfDay.fromDateTime(e.startTime);
      _end = TimeOfDay.fromDateTime(e.endTime);
    } else {
      final now = DateTime.now();
      final day = widget.initialDate ?? now;
      _date = DateTime(day.year, day.month, day.day);
      final nextHour = (now.hour + 1).clamp(0, 22);
      _start = TimeOfDay(hour: nextHour, minute: 0);
      _end = TimeOfDay(hour: nextHour + 1, minute: 0);
    }
    _reminder = e?.reminderMin ?? 10;
    _considerTravel = e?.considerTravel ?? true;
    _repeatWeekly = e?.repeatWeekly ?? false;
    _repeatUntil = e?.repeatUntil;
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime _at(TimeOfDay t) =>
      DateTime(_date.year, _date.month, _date.day, t.hour, t.minute);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime({required bool start}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        // Keep the same length when moving the start time.
        final length = _at(_end).difference(_at(_start));
        _start = picked;
        final end = _at(picked).add(length.isNegative ? Duration.zero : length);
        if (end.day == _date.day) _end = TimeOfDay.fromDateTime(end);
      } else {
        _end = picked;
      }
      _timeError = null;
    });
  }

  Future<void> _pickOnMap() async {
    final point = _point;
    final place = await context.push<Place>(
      AppRoutes.pickLocation,
      extra: point == null
          ? null
          : Place(
              name: _location.text.trim().isEmpty
                  ? 'Event location'
                  : _location.text.trim(),
              point: point,
            ),
    );
    if (place == null || !mounted) return;
    setState(() {
      _point = place.point;
      _location.text = place.name;
    });
  }

  Future<void> _pickUntil() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _repeatUntil ?? _date.add(const Duration(days: 7 * 14)),
      firstDate: _date,
      lastDate: DateTime(_date.year + 2, _date.month, _date.day),
      helpText: 'Repeat until',
    );
    if (picked != null) {
      setState(() {
        _repeatUntil = picked;
        _untilError = null;
      });
    }
  }

  Future<void> _save() async {
    final validForm = _formKey.currentState!.validate();
    final startTime = _at(_start);
    final endTime = _at(_end);
    final validTimes = endTime.isAfter(startTime);
    final until = _repeatUntil;
    final validUntil =
        !_repeatWeekly || until == null || !until.isBefore(_date);
    setState(() {
      _timeError = validTimes ? null : 'End time must be after start';
      _untilError = validUntil ? null : 'Must be on or after the first day';
    });
    if (_saving || !validForm || !validTimes || !validUntil) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final location = _location.text.trim();
    final notes = _notes.text.trim();
    final base = widget.event;
    final event = Event(
      id: base?.id,
      userId: base?.userId,
      title: _title.text.trim(),
      startTime: startTime,
      endTime: endTime,
      locationName: location.isEmpty ? null : location,
      // The map pin goes with the place name; no name, no pin.
      lat: location.isEmpty ? null : _point?.lat,
      lng: location.isEmpty ? null : _point?.lng,
      considerTravel: location.isNotEmpty && _considerTravel,
      reminderMin: _reminder,
      notes: notes.isEmpty ? null : notes,
      repeatWeekly: _repeatWeekly,
      repeatUntil: _repeatWeekly ? _repeatUntil : null,
    );
    try {
      await ref.read(eventActionsProvider).save(event);
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        showAuthSnackBar(context, "Couldn't save the event. Please try again.");
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeFormat = DateFormat('h:mm a');

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: SquareBackButton(
                    color: AppColors.iconBox,
                    icon: Icons.arrow_back,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Text('LifeFlow', style: theme.textTheme.titleMedium),
                    const SizedBox(width: 6),
                    const CircleAvatar(
                      radius: 10,
                      backgroundColor: AppColors.yellow,
                      child: Icon(Icons.add, size: 14, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _editing ? 'Edit Event' : 'Add Event',
                  style: theme.textTheme.headlineLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  "Capture what's on your mind\nand keep your day on track.",
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.muted,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 24),
                _FieldRow(
                  icon: Icons.description_outlined,
                  label: 'Event title',
                  child: _InlineField(
                    fieldKey: const Key('event_title'),
                    controller: _title,
                    hint: 'e.g. Lecture, Gym, Group meeting',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter an event title'
                        : null,
                  ),
                ),
                _FieldRow(
                  icon: Icons.calendar_month_outlined,
                  label: 'Date',
                  onTap: _pickDate,
                  child: _Value(DateFormat('EEE, d MMM y').format(_date)),
                ),
                _FieldRow(
                  icon: Icons.schedule,
                  label: 'Start time',
                  onTap: () => _pickTime(start: true),
                  child: _Value(timeFormat.format(_at(_start))),
                ),
                _FieldRow(
                  icon: Icons.schedule,
                  label: 'End time',
                  onTap: () => _pickTime(start: false),
                  error: _timeError,
                  child: _Value(timeFormat.format(_at(_end))),
                ),
                _FieldRow(
                  icon: Icons.location_on_outlined,
                  label: 'Location',
                  trailing: IconButton(
                    key: const Key('event_pick_map'),
                    tooltip: 'Pick on map',
                    onPressed: _pickOnMap,
                    icon: Icon(
                      _point != null ? Icons.map : Icons.map_outlined,
                      color: _point != null ? AppColors.amber : AppColors.ink,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InlineField(
                        fieldKey: const Key('event_location'),
                        controller: _location,
                        hint: 'e.g. Faculty of Science, Library, Zoom',
                      ),
                      if (_point != null && _location.text.trim().isNotEmpty)
                        _PinnedChip(
                          onRemove: () => setState(() => _point = null),
                        ),
                    ],
                  ),
                ),
                if (_location.text.trim().isNotEmpty)
                  _FieldRow(
                    icon: Icons.directions_walk,
                    label: 'Plan travel time',
                    trailing: Switch(
                      value: _considerTravel,
                      activeTrackColor: AppColors.yellow,
                      onChanged: (v) => setState(() => _considerTravel = v),
                    ),
                    child: _Value(
                      _point != null
                          ? 'Tell me when to leave'
                          : 'Pin it on the map for real travel time',
                    ),
                  ),
                _FieldRow(
                  icon: Icons.repeat,
                  label: 'Repeat weekly',
                  trailing: Switch(
                    key: const Key('event_repeat'),
                    value: _repeatWeekly,
                    activeTrackColor: AppColors.yellow,
                    onChanged: (v) => setState(() {
                      _repeatWeekly = v;
                      _untilError = null;
                    }),
                  ),
                  child: _Value(
                    _repeatWeekly
                        ? 'Every ${DateFormat('EEEE').format(_date)}'
                        : 'Lectures, labs, gym...',
                  ),
                ),
                if (_repeatWeekly)
                  _FieldRow(
                    icon: Icons.event_repeat,
                    label: 'Until',
                    onTap: _pickUntil,
                    error: _untilError,
                    trailing: _repeatUntil == null
                        ? null
                        : IconButton(
                            tooltip: 'No end date',
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.muted,
                            ),
                            onPressed: () => setState(() {
                              _repeatUntil = null;
                              _untilError = null;
                            }),
                          ),
                    child: _Value(
                      _repeatUntil == null
                          ? 'No end date'
                          : DateFormat('EEE, d MMM y').format(_repeatUntil!),
                    ),
                  ),
                if (widget.event?.repeatWeekly ?? false)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                    child: Text(
                      'Changes apply to every week of this event.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                _FieldRow(
                  icon: Icons.notifications_none_rounded,
                  label: 'Reminder',
                  trailing: const SizedBox.shrink(),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      key: const Key('event_reminder'),
                      value: reminderOptions.contains(_reminder)
                          ? _reminder
                          : null,
                      isDense: true,
                      isExpanded: true,
                      hint: _Value('$_reminder minutes before'),
                      borderRadius: BorderRadius.circular(16),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                      items: [
                        for (final m in reminderOptions)
                          DropdownMenuItem(
                            value: m,
                            child: Text('$m minutes before'),
                          ),
                      ],
                      onChanged: (v) => setState(() => _reminder = v!),
                    ),
                  ),
                ),
                _FieldRow(
                  icon: Icons.sticky_note_2_outlined,
                  label: 'Notes',
                  child: _InlineField(
                    fieldKey: const Key('event_notes'),
                    controller: _notes,
                    hint: 'Add any extra details...',
                    maxLines: 3,
                    maxLength: 500,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('event_save'),
                  onPressed: _saving ? null : _save,
                  child: LoadingLabel(loading: _saving, label: 'Save Event'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Grey rounded row with an icon, bold label and value (07_Add_Event).
class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.icon,
    required this.label,
    required this.child,
    this.onTap,
    this.trailing,
    this.error,
  });

  final IconData icon;
  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
            child: Row(
              children: [
                Icon(icon, color: AppColors.ink, size: 26),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 2),
                      child,
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            error!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                trailing ??
                    (onTap != null
                        ? const Icon(
                            Icons.keyboard_arrow_down,
                            color: AppColors.muted,
                          )
                        : const SizedBox.shrink()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Pinned on map" note with a button to remove the pin.
class _PinnedChip extends StatelessWidget {
  const _PinnedChip({required this.onRemove});

  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.push_pin, size: 14, color: AppColors.amber),
        const SizedBox(width: 4),
        Text(
          'Pinned on map',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(width: 4),
        InkWell(
          key: const Key('event_remove_pin'),
          onTap: onRemove,
          customBorder: const CircleBorder(),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.close, size: 14, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: AppColors.muted),
    );
  }
}

/// Borderless text field that sits inside a [_FieldRow].
class _InlineField extends StatelessWidget {
  const _InlineField({
    required this.fieldKey,
    required this.controller,
    required this.hint,
    this.validator,
    this.maxLines = 1,
    this.maxLength,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String hint;
  final FormFieldValidator<String>? validator;
  final int maxLines;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      validator: validator,
      minLines: 1,
      maxLines: maxLines,
      maxLength: maxLength,
      textCapitalization: TextCapitalization.sentences,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: hint,
        isDense: true,
        filled: false,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(vertical: 4),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
      ),
    );
  }
}
