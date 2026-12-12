import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../../domain/entities/schedule/materialization_window.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/schedule/schedule_edit.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/occurrence_activity_authority.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../history/time_entry_editor.dart';
import 'occurrence_activity_label.dart';
import 'occurrence_activity_selection.dart';

/// Opens an explicit picker for a fixed saved target, or lets global history
/// select an owned target first. The callback never starts activity by itself.
typedef OpenOccurrenceActivity = Future<void> Function(
  BuildContext context,
  WorkTarget? target,
);

/// Converts an explicit civil date to independent floating and timed windows.
/// Device midnights are constructed separately to respect short/long DST days.
MaterializationWindow occurrenceActivityDay(
  String input,
  ScheduleCalendar calendar,
) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(input.trim());
  if (match == null) {
    throw ArgumentError('Enter a date as YYYY-MM-DD.');
  }
  final date = CivilDate(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
  final day = date.dayNumber(calendar);
  final gregorian = ScheduleCalendar.gregorian.dateFromDayNumber(day);
  return MaterializationWindow(
    from: DateTime(gregorian.year, gregorian.month, gregorian.day),
    until: DateTime(gregorian.year, gregorian.month, gregorian.day + 1),
    civilFrom: day,
    civilUntil: day + 1,
  );
}

/// One displayed choice, pairing a real committed slot with its owning series.
/// No new association is authorized until the user selects the row and its
/// current token is re-read.
typedef _OccurrenceChoice = ({
  ScheduleDefinition schedule,
  ScheduleOccurrence row,
});

/// Target-first, explicitly dated discovery of existing scheduled activity.
/// A one-day window, capped series count and capped result count prevent an
/// unbounded recurrence expansion. No slot is automatically selected.
final class OccurrenceActivityPicker extends StatefulWidget {
  /// Injects the schedule/read/transaction contracts and route factory.
  /// [fixedTarget] locks task/subtask entry points; null requires explicit choice.
  const OccurrenceActivityPicker({
    super.key,
    required this.repository,
    required this.authority,
    required this.identity,
    required this.loadTargets,
    required this.activityBuilder,
    this.fixedTarget,
    this.loadHistory,
    this.clock = DateTime.now,
  });

  /// Loads only IDs already linked to this exact saved work target.
  final Future<List<String>> Function(WorkTarget)? loadHistory;

  /// Existing schedule intent and materialization authority.
  final ScheduleRepository repository;

  /// Existing-connection transaction coordinator and retained reference reader.
  final OccurrenceActivityAuthority authority;

  /// Active local identity for permanent route revocation.
  final CurrentUserProvider identity;

  /// Loads owned target display choices; IDs are revalidated by repositories.
  final Future<List<TimeTargetOption>> Function() loadTargets;

  /// Creates the same selected activity page used by the Calendar route.
  final Widget Function(OccurrenceActivitySelection) activityBuilder;

  /// Exact optional saved target; global history must choose one explicitly.
  final WorkTarget? fixedTarget;

  /// Wall clock for the initial date suggestion only, never automatic attribution.
  final DateTime Function() clock;

  /// Creates the picker-owned draft, profile guard and bounded request state.
  @override
  State<OccurrenceActivityPicker> createState() =>
      _OccurrenceActivityPickerState();
}

/// Owns discovery requests and the explicit selection until its child route returns.
final class _OccurrenceActivityPickerState
    extends State<OccurrenceActivityPicker> {
  /// Maximum number of series projected in one request; never silently truncate.
  static const _seriesLimit = 16;

  /// Maximum number of displayed committed rows across the selected day.
  static const _rowLimit = 2000;

  /// Profile captured before any asynchronous discovery begins.
  late final String _owner;

  /// Revokes the complete picker after profile changes, including away/back.
  late final StreamSubscription<Object?> _profiles;

  /// Explicit civil date draft, independent of the recorded activity interval.
  late final TextEditingController _date;

  /// Display calendar of the date draft; changing it requires another search.
  ScheduleCalendar _calendar = ScheduleCalendar.gregorian;

  /// Owned choices from the existing target loader.
  List<TimeTargetOption> _targets = const [];

  /// Exact target filter; no automatic default for the global picker.
  WorkTarget? _target;

  /// Results for the current explicit query only.
  List<_OccurrenceChoice> _rows = const [];

  /// Separate from day results so hidden rows cannot start activity.
  List<String> _history = const [];

  /// Request and child-navigation guards.
  bool _loading = true, _opening = false, _searched = false, _revoked = false;

  /// Whether target options have loaded successfully.
  bool _targetsReady = false;

  /// Visible failure, including work-limit or invalid-date rejections.
  String? _error;

  /// Generation preventing late publication after a draft/profile change.
  int _generation = 0;

  /// Current owner and still mounted, permanently false after revocation.
  bool get _current =>
      mounted &&
      !_revoked &&
      _owner.isNotEmpty &&
      widget.identity.userId == _owner;

  /// Captures the profile, initializes an editable date and loads owned targets.
  @override
  void initState() {
    super.initState();
    _owner = widget.identity.userId;
    _target = widget.fixedTarget;
    final today = widget.clock().toLocal();
    _date = TextEditingController(
      text: CivilDate(today.year, today.month, today.day).coordinate,
    );
    _profiles = widget.identity.userChanges.listen(
      (user) {
        if (user?.id != _owner) _revoke();
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
    unawaited(_loadTargets());
  }

  /// Clears old-profile results and blocks any delayed request or row activation.
  void _revoke() {
    if (!mounted || _revoked) {
      return;
    }
    ++_generation;
    setState(() {
      _revoked = true;
      _targets = const [];
      _rows = const [];
      _history = const [];
    });
  }

  /// Loads the exact owned target choices; never silently selects a global target.
  Future<void> _loadTargets() async {
    if (!_current) {
      return;
    }
    final token = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      _targetsReady = false;
    });
    try {
      final values = await widget.loadTargets();
      if (!_current || token != _generation) {
        return;
      }
      if (_target != null &&
          !values.any((option) => option.target == _target)) {
        throw StateError('The selected task or subtask is unavailable.');
      }
      setState(() {
        _targets = values;
        _targetsReady = true;
      });
    } on Object {
      if (_current && token == _generation) {
        setState(
          () => _error = 'Unable to load owned activity targets. Retry.',
        );
      }
    } finally {
      if (_current && token == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  /// Invalidates results when the user changes a search criterion.
  void _changed() {
    ++_generation;
    setState(() {
      _rows = const [];
      _history = const [];
      _searched = false;
      _error = null;
    });
  }

  /// Reads associations without materializing slots or filtering by eligibility.
  Future<void> _saved() async {
    final target = _target;
    if (!_current || target == null || _loading || _opening) return;
    final token = ++_generation;
    setState(() {
      _loading = true;
      _searched = false;
      _error = null;
      _rows = const [];
      _history = const [];
    });
    try {
      final ids = await widget.loadHistory!(target);
      if (!_current || token != _generation) return;
      setState(() {
        _history = ids;
        if (ids.isEmpty) _error = 'No saved occurrence activity.';
      });
    } on Object {
      if (_current && token == _generation) {
        setState(() => _error = 'Saved activity unavailable. Retry.');
      }
    } finally {
      if (_current && token == _generation) setState(() => _loading = false);
    }
  }

  /// Searches one explicit day for the exact target and every supported series.
  /// Each existing repository request retains its own recurrence work bound.
  /// Partial results are not exposed as complete if one series fails.
  Future<void> _search() async {
    final target = _target;
    if (!_current || !_targetsReady || _loading || _opening || target == null) {
      return;
    }
    final token = ++_generation;
    setState(() {
      _loading = true;
      _rows = const [];
      _history = const [];
      _searched = false;
      _error = null;
    });
    try {
      final window = occurrenceActivityDay(_date.text, _calendar);
      final result = await widget.repository.forTarget(target);
      final definitions = result.fold(
        (failure) => throw StateError(failure.message),
        (value) => value,
      );
      final supported = definitions
          .where((series) => series.rule.time.shape != ScheduleShape.legacy)
          .toList();
      if (supported.length > _seriesLimit) {
        throw StateError(
          'Too many series for one picker request. Select the occurrence in Calendar.',
        );
      }
      final rows = <_OccurrenceChoice>[];
      for (final schedule in supported) {
        if (!_current || token != _generation) {
          return;
        }
        if (schedule.target != target || schedule.ownerId != _owner) {
          throw StateError('Activity target changed.');
        }
        final materialized = await widget.repository.materialize(
          schedule,
          window,
        );
        final occurrences = materialized.fold(
          (failure) => throw StateError(failure.message),
          (value) => value,
        );
        for (final row in occurrences) {
          if (row.scheduleId == schedule.id &&
              row.original != null &&
              row.state != ScheduledOccurrenceState.cancelled &&
              window.includes(row.placement)) {
            rows.add((schedule: schedule, row: row));
          }
        }
        if (rows.length > _rowLimit) {
          throw StateError(
            'This day has too many occurrences. Use the Calendar workspace.',
          );
        }
      }
      rows.sort((a, b) {
        final day = (a.row.placement.civilDay ?? window.civilFrom).compareTo(
          b.row.placement.civilDay ?? window.civilFrom,
        );
        if (day != 0) {
          return day;
        }
        final time = (a.row.startsAt?.millisecondsSinceEpoch ?? 0).compareTo(
          b.row.startsAt?.millisecondsSinceEpoch ?? 0,
        );
        return time != 0 ? time : a.row.id.compareTo(b.row.id);
      });
      if (_current && token == _generation) {
        setState(() {
          _rows = List.unmodifiable(rows);
          _searched = true;
        });
      }
    } on Object catch (error) {
      if (_current && token == _generation) {
        setState(
          () => _error = error is StateError
              ? error.message
              : error is ArgumentError
              ? error.message.toString()
              : 'Unable to load occurrences. Retry.',
        );
      }
    } finally {
      if (_current && token == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  /// Opens either a compared day result or an exact saved ID in history mode.
  /// Captures the current durable token for the subsequent atomic command gate.
  Future<void> _open(_OccurrenceChoice? choice, {String? saved}) async {
    final target = _target;
    if (!_current || _opening || _loading || target == null) return;
    if (choice == null
        ? !_history.contains(saved)
        : (!_rows.contains(choice) || choice.schedule.target != target)) {
      return;
    }
    setState(() {
      _opening = true;
      _error = null;
    });
    OccurrenceActivitySelection? selection;
    try {
      // Resolve an explicit stored ID back to its own series. A hidden skip
      // can be inspected but cannot pass the new-activity command gate.
      var series = choice?.schedule;
      if (series == null) {
        final ref = await widget.authority.reference(target, saved!);
        if (!_current || ref == null) throw StateError('Unavailable');
        final definitions = (await widget.repository.forTarget(target))
            .fold((f) => throw f, (v) => v);
        series = definitions.singleWhere(
          (s) =>
              s.id == ref.scheduleId &&
              s.target == target &&
              s.ownerId == _owner &&
              s.rule.time.shape != ScheduleShape.legacy,
        );
      }
      if (!_current) return;
      final result = await widget.repository.occurrenceForEdit(
        series,
        saved ?? choice!.row.id,
      );
      if (!_current) {
        return;
      }
      final observed = result.fold<OccurrenceEditState?>(
        (_) => null,
        (value) => value,
      );
      if (observed == null ||
          observed.occurrence.id != (saved ?? choice!.row.id) ||
          (choice != null &&
              (observed.occurrence != choice.row ||
                  observed.occurrence.moved != choice.row.moved ||
                  (observed.exception != null &&
                      observed.exception!.destination == null)))) {
        throw StateError(
          'Occurrence changed. Search again and select it explicitly.',
        );
      }
      final label = _targets
          .singleWhere((option) => option.target == target)
          .label;
      final captured = OccurrenceActivitySelection(
        repository: widget.repository,
        authority: widget.authority,
        identity: widget.identity,
        observed: observed,
        historyOnly: saved != null,
        label:
            '$label · ${describeOccurrenceReference(OccurrenceActivityReference.fromOccurrence(observed.occurrence))} · ${observed.occurrence.state.name}${observed.exception != null && observed.exception!.destination == null ? " · Skipped" : ""}',
      );
      selection = captured;
      if (!captured.current || !mounted) {
        return;
      }
      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => widget.activityBuilder(captured),
        ),
      );
    } on Object {
      if (_current) {
        setState(() {
          _rows = const [];
          _history = const [];
          _searched = false;
          _error = saved == null
              ? 'Occurrence changed or is unavailable. Search again.'
              : 'Saved occurrence unavailable. Retired and legacy slots cannot be opened.';
        });
      }
    } finally {
      selection?.dispose();
      if (_current) {
        setState(() => _opening = false);
      }
    }
  }

  /// Invalidates pending callbacks, cancels identity observation and releases text.
  @override
  void dispose() {
    ++_generation;
    unawaited(_profiles.cancel());
    _date.dispose();
    super.dispose();
  }

  /// Builds the search form inside the same lazy scroll surface as results.
  /// Small landscape windows and enlarged RTL text do not reserve a fixed
  /// header height or squeeze an Expanded result area to negative space.
  Widget _searchForm(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Select an exact scheduled slot. The actual work date can differ. Nothing is selected automatically.',
        ),
        if (widget.fixedTarget == null)
          DropdownButton<WorkTarget>(
            key: const ValueKey('activity-picker-target'),
            value: _target,
            isExpanded: true,
            hint: const Text('Choose task or subtask'),
            items: [
              for (final option in _targets)
                DropdownMenuItem(
                  value: option.target,
                  child: Text(option.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: _loading || _opening
                ? null
                : (target) {
                    _target = target;
                    _changed();
                  },
          )
        else if (_targetsReady)
          Text(
            _targets.singleWhere((option) => option.target == _target).label,
          ),
        DropdownButton<ScheduleCalendar>(
          key: const ValueKey('activity-picker-calendar'),
          value: _calendar,
          isExpanded: true,
          items: const [
            DropdownMenuItem(
              value: ScheduleCalendar.gregorian,
              child: Text('Gregorian'),
            ),
            DropdownMenuItem(
              value: ScheduleCalendar.jalali,
              child: Text('Jalali'),
            ),
          ],
          onChanged: _loading || _opening
              ? null
              : (calendar) {
                  if (calendar == null || calendar == _calendar) {
                    return;
                  }
                  try {
                    final day = occurrenceActivityDay(
                      _date.text,
                      _calendar,
                    ).civilFrom;
                    _date.text = calendar.dateFromDayNumber(day).coordinate;
                  } on Object {
                    _date.clear();
                  }
                  _calendar = calendar;
                  _changed();
                },
        ),
        TextField(
          key: const ValueKey('activity-picker-date'),
          controller: _date,
          enabled: !_loading && !_opening,
          keyboardType: TextInputType.datetime,
          decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)'),
          onChanged: (_) => _changed(),
        ),
        FilledButton(
          onPressed: _loading || _opening || !_targetsReady || _target == null
              ? null
              : _search,
          child: const Text('Find occurrences'),
        ),
        if (widget.loadHistory != null)
          TextButton(
            onPressed: _loading || _opening || !_targetsReady || _target == null
                ? null
                : _saved,
            child: const Text('Saved activity & historical targets'),
          ),
        if (!_targetsReady && !_loading)
          TextButton(
            onPressed: _loadTargets,
            child: const Text('Retry targets'),
          ),
        if (_loading || _opening) const LinearProgressIndicator(),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (_history.isNotEmpty)
          const Text(
            'Saved activity across all dates. Open a slot to review targets or correct records.',
          ),
        if (_history.isEmpty && !_searched && !_loading && _error == null)
          const Text('Choose a target and date to search.'),
        if (_searched && _rows.isEmpty)
          const Text(
            'No eligible scheduled occurrences on this day. Skipped, cancelled and legacy slots are not offered.',
          ),
      ],
    ),
  );

  /// Scrollable target/date chooser with explicit loading, empty and error states.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Select occurrence')),
    body: !_current
        ? const Center(child: Text('Profile changed. Close this picker.'))
        : SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView.builder(
                  key: const ValueKey('activity-picker-list'),
                  itemCount: _rows.length + _history.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _searchForm(context);
                    }
                    if (_history.isNotEmpty) {
                      final id = _history[index - 1];
                      return ListTile(
                        title: Text('Saved occurrence $id'),
                        subtitle: OccurrenceActivityLabel(
                          key: ValueKey(id),
                          target: _target!,
                          occurrenceId: id,
                          readReference: widget.authority.reference,
                        ),
                        enabled: !_opening && !_loading,
                        onTap: () => _open(null, saved: id),
                      );
                    }
                    final choice = _rows[index - 1];
                    return ListTile(
                      key: ValueKey(('activity-picker-slot', choice.row.id)),
                      title: Text(
                        describeOccurrenceReference(
                          OccurrenceActivityReference.fromOccurrence(
                            choice.row,
                          ),
                        ),
                      ),
                      subtitle: Text(
                        choice.row.state == ScheduledOccurrenceState.completed
                            ? 'Completed · late activity allowed'
                            : 'Planned',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      enabled: !_loading && !_opening,
                      onTap: () => _open(choice),
                    );
                  },
                ),
              ),
            ),
          ),
  );
}
