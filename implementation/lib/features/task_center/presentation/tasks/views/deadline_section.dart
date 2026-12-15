import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import 'package:zamaan/features/task_center/domain/entities/deadline.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/deadline_repository.dart';

/// Deadline copy follows the active interface locale, not the input calendar.
String deadlineText(BuildContext context, String en, String fa) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'fa' ? fa : en;

/// Returns the appropriate civil calendar for a locale, with a safe fallback
/// for dates outside the supported Jalali interval.
ScheduleCalendar _displayCalendar(BuildContext context, int day) {
  const jalali = ScheduleCalendar.jalali;
  return Localizations.maybeLocaleOf(context)?.languageCode == 'fa' &&
          day >= jalali.firstDayNumber &&
          day <= jalali.lastDayNumber
      ? jalali
      : ScheduleCalendar.gregorian;
}

/// Fixed-width wall time used by both summaries and the input controller.
String _wall(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

/// Displays the nominal civil coordinate and fixed timezone, not a device-zone
/// reinterpretation of the stored instant. The editor also shows UTC readback.
String deadlineLabel(BuildContext context, DeadlineValue value) {
  final intent = value.intent;
  final calendar = _displayCalendar(context, intent.civilDay);
  final date = calendar.dateFromDayNumber(intent.civilDay).coordinate;
  final label = calendar == ScheduleCalendar.jalali
      ? deadlineText(context, 'Jalali', 'شمسی')
      : deadlineText(context, 'Gregorian', 'میلادی');
  return '$date ($label)${intent.minuteOfDay == null ? '' : ' · ${_wall(intent.minuteOfDay!)} ${intent.timezoneId}'}';
}

/// Independent saved-task/subtask deadline editor. Local draft controls never
/// save or overwrite the surrounding task form; the repository owns the write.
class DeadlineSection extends StatefulWidget {
  /// Captures the exact saved target and the originating workspace dependencies.
  const DeadlineSection({
    super.key,
    required this.target,
    required this.repository,
    required this.identity,
    required this.enabled,
  });

  /// Saved task or subtask identity.
  final WorkTarget target;

  /// Originating generation-fenced deadline authority.
  final DeadlineRepository repository;

  /// Live profile selection; loss of this route's owner revokes the draft.
  final CurrentUserProvider identity;

  /// False while the surrounding task draft is submitting.
  final bool enabled;

  /// Owns transient fields and asynchronous lifetime only.
  @override
  State<DeadlineSection> createState() => _DeadlineSectionState();
}

/// Owns the editable deadline observation, never persisted task status.
class _DeadlineSectionState extends State<DeadlineSection> {
  /// Captured owner and sticky revocation prevent stale-route reuse after travel
  /// between profiles (even when the old profile becomes selected again).
  late final String _owner = widget.identity.userId;

  /// Whether profile loss has invalidated this editor permanently.
  bool _revoked = false;

  /// Profile observer cancelled on disposal.
  late final StreamSubscription<Object?> _profiles;

  /// Refreshes the derived overdue label without any persistence or projection.
  Timer? _refresh;

  /// Exact saved baseline; null means loading failed or has not finished.
  DeadlineObservation? _observed;

  /// Serialized load/save/zone-capture state.
  bool _busy = false;

  /// Whether local input is visible.
  bool _editing = false;

  /// Locale-independent calendar selector for input.
  ScheduleCalendar _calendar = ScheduleCalendar.gregorian;

  /// Whether the draft contains a wall time and fixed zone.
  bool _timed = false;

  /// Raw civil input, retained until explicit cancel or successful save.
  final _date = TextEditingController();

  /// Raw wall minute input.
  final _time = TextEditingController();

  /// Explicit named zone input.
  final _zone = TextEditingController();

  /// Localized, user-visible error for the current form operation.
  String? _error;

  /// Safe route-lifetime predicate, also checked within persistence.
  bool get _owned => mounted && !_revoked && widget.identity.userId == _owner;

  /// Whether controls may begin a new operation.
  bool get _enabled => _owned && widget.enabled && !_busy;

  /// Loads only the captured saved target and starts a presentation clock.
  @override
  void initState() {
    super.initState();
    // Force capture before the first asynchronous profile callback.
    final owner = _owner;
    _profiles = widget.identity.userChanges.listen((user) {
      if (mounted && !_revoked && user?.id != owner) {
        setState(() {
          _revoked = true;
          _observed = null;
          _editing = false;
        });
      }
    });
    _refresh = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_owned && _observed?.value != null) setState(() {});
    });
    unawaited(_load());
  }

  /// Releases local controllers and subscriptions; no shared service disposal.
  @override
  void dispose() {
    _refresh?.cancel();
    unawaited(_profiles.cancel());
    _date.dispose();
    _time.dispose();
    _zone.dispose();
    super.dispose();
  }

  /// Reads a fresh optimistic snapshot. A failure never becomes an empty
  /// authorized deadline that could overwrite an existing one.
  Future<void> _load() async {
    if (!_owned || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _observed = null;
      _editing = false;
    });
    final result = await widget.repository.observe(_owner, widget.target);
    if (!mounted || !_owned) return;
    setState(() {
      _busy = false;
      result.fold(
        (failure) => _error = deadlineText(
          context,
          'Could not load deadline. Reload to retry.',
          'بارگیری مهلت ممکن نیست. دوباره تلاش کنید.',
        ),
        (value) => _observed = value,
      );
    });
  }

  /// Starts an independent edit with the current locale's calendar and saved
  /// wall intent. If no deadline exists, only a floating current date is seeded.
  void _edit() {
    if (!_enabled || _observed == null) return;
    final intent = _observed!.value?.intent;
    final now = widget.repository.now();
    final day =
        intent?.civilDay ??
        CivilDate(
          now.year,
          now.month,
          now.day,
        ).dayNumber(ScheduleCalendar.gregorian);
    setState(() {
      _calendar = _displayCalendar(context, day);
      _date.text = _calendar.dateFromDayNumber(day).coordinate;
      _timed = intent?.minuteOfDay != null;
      _time.text = _timed ? _wall(intent!.minuteOfDay!) : '09:00';
      _zone.text = intent?.timezoneId ?? '';
      _error = null;
      _editing = true;
    });
  }

  /// Converts Persian/Arabic digits without accepting an ambiguous date syntax.
  String _digits(String value) => String.fromCharCodes(
    value.trim().codeUnits.map((unit) {
      if (unit >= 0x06f0 && unit <= 0x06f9) return unit - 0x06f0 + 48;
      if (unit >= 0x0660 && unit <= 0x0669) return unit - 0x0660 + 48;
      return unit;
    }),
  );

  /// Parses the exact current calendar coordinate; invalid days never clamp.
  int _day() {
    final raw = _digits(_date.text);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) {
      throw ArgumentError('Invalid date');
    }
    final parts = raw.split('-').map(int.parse).toList();
    return CivilDate(parts[0], parts[1], parts[2]).dayNumber(_calendar);
  }

  /// Changes the input calendar by conversion, never by reinterpreting numbers.
  void _selectCalendar(ScheduleCalendar? calendar) {
    if (calendar == null || calendar == _calendar || !_enabled) return;
    try {
      final date = calendar.dateFromDayNumber(_day()).coordinate;
      setState(() {
        _calendar = calendar;
        _date.text = date;
        _error = null;
      });
    } on ArgumentError {
      setState(
        () => _error = deadlineText(
          context,
          'Enter a valid supported date before switching calendars.',
          'پیش از تغییر تقویم، تاریخ معتبر وارد کنید.',
        ),
      );
    }
  }

  /// Captures a fixed zone only after the user asks for it. No UTC fallback.
  Future<void> _useDeviceZone() async {
    if (!_enabled) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final zone = await widget.repository.captureDeviceZone();
      if (_owned) setState(() => _zone.text = zone);
    } catch (_) {
      if (mounted && _owned) {
        setState(
          () => _error = deadlineText(
            context,
            'Device zone unavailable. Enter a named timezone.',
            'منطقهٔ زمانی دستگاه در دسترس نیست. نام منطقهٔ زمانی را وارد کنید.',
          ),
        );
      }
    } finally {
      if (_owned) setState(() => _busy = false);
    }
  }

  /// Validates the visible raw form before creating one deterministic intent.
  void _save() {
    if (!_enabled) return;
    try {
      final day = _day();
      if (!_timed) {
        unawaited(_commit(DeadlineIntent(day)));
        return;
      }
      final time = _digits(_time.text);
      if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(time)) {
        throw ArgumentError('Invalid time');
      }
      final parts = time.split(':').map(int.parse).toList();
      unawaited(
        _commit(
          DeadlineIntent(
            day,
            minuteOfDay: parts[0] * 60 + parts[1],
            timezoneId: _zone.text.trim(),
          ),
        ),
      );
    } on ArgumentError {
      setState(
        () => _error = deadlineText(
          context,
          'Enter a valid date, time and named timezone when required.',
          'تاریخ و در صورت نیاز ساعت و نام منطقهٔ زمانی معتبر وارد کنید.',
        ),
      );
    }
  }

  /// Removes only the deadline after separate confirmation, not the saved task.
  Future<void> _remove() async {
    if (!_enabled || _observed?.value == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(deadlineText(context, 'Remove deadline?', 'مهلت حذف شود؟')),
        content: Text(
          deadlineText(
            context,
            'The task, schedules and recorded activity remain unchanged.',
            'کار، برنامه‌ها و فعالیت‌های ثبت‌شده تغییر نمی‌کنند.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(deadlineText(context, 'Cancel', 'انصراف')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(deadlineText(context, 'Remove', 'حذف')),
          ),
        ],
      ),
    );
    if (confirmed == true && _enabled) {
      await _commit(null);
    }
  }

  /// Submits one immutable observation and validates the route again inside
  /// the transaction. A rejection requires explicit reload before another write.
  Future<void> _commit(DeadlineIntent? intent) async {
    final observed = _observed;
    if (!_enabled || observed == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.repository.replace(
      observed,
      intent,
      current: () => _owned && widget.enabled,
    );
    if (!mounted || !_owned) return;
    setState(() {
      _busy = false;
      result.fold(
        (failure) {
          _observed = null;
          _error = deadlineText(
            context,
            'Deadline was not saved. Reload and verify the date and timezone.',
            'مهلت ذخیره نشد. دوباره بارگیری و تاریخ و منطقهٔ زمانی را بررسی کنید.',
          );
        },
        (saved) {
          _observed = saved;
          _editing = false;
        },
      );
    });
  }

  /// Bilingual controls appear only for a saved target. No hidden automation
  /// marks work done, changes recurrence or creates reminders.
  @override
  Widget build(BuildContext context) {
    final value = _observed?.value;
    final enabled = _enabled && _observed != null;
    return EditorSection(
      title: deadlineText(context, 'Deadline', 'مهلت'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_owned)
            Text(
              deadlineText(
                context,
                'Profile changed. Reopen details.',
                'نمایه تغییر کرد. جزئیات را دوباره باز کنید.',
              ),
            )
          else ...[
            if (_busy) const LinearProgressIndicator(),
            if (value != null) ...[
              Text(deadlineLabel(context, value)),
              if (value.isOverdueAt(widget.repository.now()))
                Text(
                  deadlineText(context, 'Overdue', 'مهلت گذشته'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (value.dueMs case final ms?)
                Text(
                  '${deadlineText(context, 'Resolved UTC', 'زمان قطعی UTC')}: ${DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String()}',
                ),
            ] else if (_observed != null)
              Text(deadlineText(context, 'No deadline', 'بدون مهلت')),
            if (_error case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_observed == null && !_busy)
              OutlinedButton(
                onPressed: _enabled ? _load : null,
                child: Text(
                  deadlineText(
                    context,
                    'Reload deadline',
                    'بارگیری دوبارهٔ مهلت',
                  ),
                ),
              ),
            if (_observed != null && !_editing)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton(
                    key: ValueKey(('deadline-edit', widget.target)),
                    onPressed: enabled ? _edit : null,
                    child: Text(
                      value == null
                          ? deadlineText(context, 'Add deadline', 'افزودن مهلت')
                          : deadlineText(
                              context,
                              'Edit deadline',
                              'ویرایش مهلت',
                            ),
                    ),
                  ),
                  if (value != null)
                    TextButton(
                      key: ValueKey(('deadline-remove', widget.target)),
                      onPressed: enabled ? _remove : null,
                      child: Text(
                        deadlineText(context, 'Remove deadline', 'حذف مهلت'),
                      ),
                    ),
                ],
              ),
            if (_editing && _observed != null) ...[
              DropdownButton<ScheduleCalendar>(
                key: ValueKey(('deadline-calendar', widget.target)),
                value: _calendar,
                isExpanded: true,
                onChanged: enabled ? _selectCalendar : null,
                items: [
                  DropdownMenuItem(
                    value: ScheduleCalendar.gregorian,
                    child: Text(deadlineText(context, 'Gregorian', 'میلادی')),
                  ),
                  DropdownMenuItem(
                    value: ScheduleCalendar.jalali,
                    child: Text(deadlineText(context, 'Jalali', 'شمسی')),
                  ),
                ],
              ),
              TextField(
                key: ValueKey(('deadline-date', widget.target)),
                controller: _date,
                enabled: enabled,
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: deadlineText(
                    context,
                    'Date (YYYY-MM-DD)',
                    'تاریخ (سال-ماه-روز)',
                  ),
                ),
              ),
              // Keep tile ink above the opaque EditorSection decoration.
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  key: ValueKey(('deadline-timed', widget.target)),
                  value: _timed,
                  onChanged: enabled
                      ? (value) => setState(() => _timed = value)
                      : null,
                  title: Text(
                    deadlineText(context, 'Specific time', 'ساعت مشخص'),
                  ),
                ),
              ),
              if (_timed) ...[
                TextField(
                  key: ValueKey(('deadline-time', widget.target)),
                  controller: _time,
                  enabled: enabled,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.datetime,
                  decoration: InputDecoration(
                    labelText: deadlineText(
                      context,
                      'Wall time (HH:mm)',
                      'ساعت (HH:mm)',
                    ),
                  ),
                ),
                TextField(
                  key: ValueKey(('deadline-zone', widget.target)),
                  controller: _zone,
                  enabled: enabled,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: deadlineText(
                      context,
                      'Fixed timezone (IANA)',
                      'منطقهٔ زمانی ثابت (IANA)',
                    ),
                    hintText: 'Asia/Tehran',
                  ),
                ),
                TextButton(
                  onPressed: enabled ? _useDeviceZone : null,
                  child: Text(
                    deadlineText(
                      context,
                      'Use device timezone',
                      'استفاده از منطقهٔ زمانی دستگاه',
                    ),
                  ),
                ),
                Text(
                  deadlineText(
                    context,
                    'The resolved instant stays fixed when you travel. DST gaps shift forward; overlaps use the earlier instant.',
                    'زمان قطعی با سفر تغییر نمی‌کند. شکاف ساعت تابستانی به جلو منتقل و در هم‌پوشانی، زمان زودتر انتخاب می‌شود.',
                  ),
                ),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton(
                    key: ValueKey(('deadline-save', widget.target)),
                    onPressed: enabled ? _save : null,
                    child: Text(
                      deadlineText(context, 'Save deadline', 'ذخیرهٔ مهلت'),
                    ),
                  ),
                  TextButton(
                    onPressed: enabled
                        ? () => setState(() {
                            _editing = false;
                            _error = null;
                          })
                        : null,
                    child: Text(deadlineText(context, 'Cancel', 'انصراف')),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
