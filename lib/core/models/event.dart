/// A scheduled event such as a lecture or meeting (`events` table).
class Event {
  const Event({
    this.id,
    this.userId,
    required this.title,
    required this.startTime,
    required this.endTime,
    this.locationName,
    this.lat,
    this.lng,
    this.considerTravel = false,
    this.reminderMin = 15,
    this.notes,
    this.repeatWeekly = false,
    this.repeatUntil,
    this.seriesStart,
  });

  final String? id;
  final String? userId;
  final String title;
  final DateTime startTime;
  final DateTime endTime;
  final String? locationName;
  final double? lat;
  final double? lng;

  /// Whether travel time should be planned before this event.
  final bool considerTravel;

  /// Minutes before [startTime] to remind the user.
  final int reminderMin;

  final String? notes;

  /// Happens every week on the same weekday and time.
  final bool repeatWeekly;

  /// Last day (inclusive, local date) of a weekly event; null = no end.
  final DateTime? repeatUntil;

  /// For one week's copy of a weekly event: the first event's start time.
  /// Null for the stored event itself.
  final DateTime? seriesStart;

  /// True for a generated weekly copy (not the first event of the series).
  bool get isRepeat => seriesStart != null && seriesStart != startTime;

  /// Unique per occurrence, so weekly copies don't share reminders.
  String get occurrenceKey {
    final base = id ?? title;
    return repeatWeekly ? '$base@${startTime.millisecondsSinceEpoch}' : base;
  }

  bool get hasLocation => lat != null && lng != null;

  /// True when there is somewhere to travel to: coordinates or a place name.
  bool get hasPlace =>
      hasLocation || (locationName?.trim().isNotEmpty ?? false);

  Duration get duration => endTime.difference(startTime);

  factory Event.fromMap(Map<String, dynamic> map) {
    return Event(
      id: map['id'] as String?,
      userId: map['user_id'] as String?,
      title: map['title'] as String,
      startTime: DateTime.parse(map['start_time'] as String).toLocal(),
      endTime: DateTime.parse(map['end_time'] as String).toLocal(),
      locationName: map['location_name'] as String?,
      lat: (map['lat'] as num?)?.toDouble(),
      lng: (map['lng'] as num?)?.toDouble(),
      considerTravel: (map['consider_travel'] as bool?) ?? false,
      reminderMin: (map['reminder_min'] as num?)?.toInt() ?? 15,
      notes: map['notes'] as String?,
      repeatWeekly: (map['repeat_weekly'] as bool?) ?? false,
      repeatUntil: map['repeat_until'] == null
          ? null
          : DateTime.parse(map['repeat_until'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      'title': title,
      'start_time': startTime.toUtc().toIso8601String(),
      'end_time': endTime.toUtc().toIso8601String(),
      'location_name': locationName,
      'lat': lat,
      'lng': lng,
      'consider_travel': considerTravel,
      'reminder_min': reminderMin,
      'notes': notes,
      'repeat_weekly': repeatWeekly,
      'repeat_until': repeatWeekly && repeatUntil != null
          ? _dateOnly(repeatUntil!)
          : null,
    };
  }

  Event copyWith({
    String? title,
    DateTime? startTime,
    DateTime? endTime,
    String? locationName,
    double? lat,
    double? lng,
    bool? considerTravel,
    int? reminderMin,
    String? notes,
    bool? repeatWeekly,
    DateTime? repeatUntil,
    DateTime? seriesStart,
  }) {
    return Event(
      id: id,
      userId: userId,
      title: title ?? this.title,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      locationName: locationName ?? this.locationName,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      considerTravel: considerTravel ?? this.considerTravel,
      reminderMin: reminderMin ?? this.reminderMin,
      notes: notes ?? this.notes,
      repeatWeekly: repeatWeekly ?? this.repeatWeekly,
      repeatUntil: repeatUntil ?? this.repeatUntil,
      seriesStart: seriesStart ?? this.seriesStart,
    );
  }
}

String _dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
