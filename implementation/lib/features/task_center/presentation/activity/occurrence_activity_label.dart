import 'package:material_ui/material_ui.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/occurrence_activity_authority.dart';
import '../history/history_filters.dart' show historyText;

/// Injected read-only historical lookup; callers never infer an association.
typedef OccurrenceReferenceReader =
    Future<OccurrenceActivityReference?> Function(
      WorkTarget target,
      String occurrenceId,
    );

/// Formats retained civil coordinates and UTC timing independently. Original
/// nominal dates (including invalid clamped dates) are shown as recorded,
/// not normalized into another slot; legacy dates are never invented.
String describeOccurrenceReference(
  OccurrenceActivityReference reference, {
  BuildContext? context,
}) {
  /// Defaults to English for consumers without a widget locale.
  String text(String english, String persian) =>
      context == null ? english : historyText(context, english, persian);
  final parts = <String>[];
  final day = reference.civilDay;
  if (day != null &&
      day >= ScheduleCalendar.gregorian.firstDayNumber &&
      day <= ScheduleCalendar.gregorian.lastDayNumber) {
    final date = ScheduleCalendar.gregorian.dateFromDayNumber(day);
    parts.add('${date.coordinate} (${text('Gregorian', 'میلادی')})');
    if (day >= ScheduleCalendar.jalali.firstDayNumber &&
        day <= ScheduleCalendar.jalali.lastDayNumber) {
      parts.add(
        '${ScheduleCalendar.jalali.dateFromDayNumber(day).coordinate} (${text('Jalali', 'جلالی')})',
      );
    }
  }
  final start = reference.startsAt;
  final end = reference.endsAt;
  if (start == null) {
    parts.add(text('All day', 'تمام روز'));
  } else {
    parts.add(
      'UTC ${start.toUtc().toIso8601String()}${end == null ? '' : ' – ${end.toUtc().toIso8601String()}'}',
    );
    if (reference.zone != null) {
      parts.add('${text('Zone', 'منطقهٔ زمانی')}: ${reference.zone}');
    }
  }
  final original = RegExp(
    r'^v1:(\d+):(gregorian|jalali):(\d{4}-\d{2}-\d{2})/(date|\d{4})$',
  ).firstMatch(reference.nominalKey);
  if (original != null) {
    final minute = int.tryParse(original.group(4)!);
    final time = minute == null
        ? text('All day', 'تمام روز')
        : '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
    parts.add(
      '${text('Original', 'زمان‌بندی اولیه')}: ${original.group(3)} '
      '(${original.group(2) == 'jalali' ? text('jalali', 'جلالی') : text('gregorian', 'میلادی')}) '
      '$time · ${text('origin', 'بازبینی اولیه')} ${original.group(1)}',
    );
  } else {
    parts.add(
      text(
        'Original civil coordinates unavailable (legacy)',
        'تاریخ اولیهٔ رخداد قدیمی در دسترس نیست',
      ),
    );
  }
  if (reference.moved) {
    parts.add(text('Moved', 'جابه‌جاشده'));
  }
  parts.add('${text('Series', 'سری')} ${reference.scheduleId}');
  return parts.join(' · ');
}

/// Finite, owner-scoped read for an already linked timer/history row. The
/// saved placement is retained by the domain; reopening reloads the reference.
/// Failure preserves the exact opaque identity rather than inventing a date.
final class OccurrenceActivityLabel extends StatefulWidget {
  /// Requires the exact [target] and [occurrenceId] from the saved activity.
  const OccurrenceActivityLabel({
    super.key,
    required this.target,
    required this.occurrenceId,
    this.readReference,
    this.maxLines,
  });

  /// Exact saved task/subtask.
  final WorkTarget target;

  /// Exact saved slot ID, never a lookup based on time overlap.
  final String occurrenceId;

  /// Optional injected owner-scoped reader (production always supplies it).
  final OccurrenceReferenceReader? readReference;

  /// Optional compact preview; the full reference remains available by tooltip.
  final int? maxLines;

  /// Creates the finite-read lifecycle owner.
  @override
  State<OccurrenceActivityLabel> createState() =>
      _OccurrenceActivityLabelState();
}

/// Retains the future through timer ticks and unrelated widget rebuilds.
final class _OccurrenceActivityLabelState
    extends State<OccurrenceActivityLabel> {
  /// Pending finite reference lookup.
  late Future<OccurrenceActivityReference?> _reference;

  /// Captures a new lookup only when the exact association/reader changes.
  Future<OccurrenceActivityReference?> _read() =>
      widget.readReference?.call(widget.target, widget.occurrenceId) ??
      Future.value(null);

  /// Begins the read on mount.
  @override
  void initState() {
    super.initState();
    _reference = _read();
  }

  /// Prevents reuse of another slot's previous result when a list row changes.
  @override
  void didUpdateWidget(covariant OccurrenceActivityLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target ||
        oldWidget.occurrenceId != widget.occurrenceId ||
        oldWidget.readReference != widget.readReference) {
      _reference = _read();
    }
  }

  /// Shows the precise saved placement or an explicit unavailable fallback.
  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<OccurrenceActivityReference?>(
    future: _reference,
    builder: (_, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return Text(
          historyText(
            context,
            'Loading occurrence reference…',
            'در حال بارگذاری جزئیات رخداد…',
          ),
        );
      }
      final value = snapshot.data;
      final label = value == null || snapshot.hasError
          ? '${historyText(context, 'Occurrence details unavailable', 'جزئیات رخداد در دسترس نیست')} · ${widget.occurrenceId}'
          : '${historyText(context, 'Occurrence', 'رخداد')}: ${describeOccurrenceReference(value, context: context)}';
      return Tooltip(
        message: label,
        child: Text(
          label,
          maxLines: widget.maxLines,
          overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
        ),
      );
    },
  );
}
