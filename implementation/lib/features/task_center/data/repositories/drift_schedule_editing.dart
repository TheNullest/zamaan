part of 'drift_schedule_repository.dart';

/// One in-scope occurrence and its nominal segment. When `frozenPrefix` is
/// true, keep its base rule but still evaluate any independent move.
typedef _SeriesSlot = ({
  QueryRow row,
  ScheduleOccurrence item,
  ScheduleSegment segment,
  bool frozenPrefix,
});

/// Snapshot plus deterministic changes shared by preview and confirmation.
/// The observed rows and segments protect the same timeline throughout the
/// edit. Retention carries durable evidence forward; retirement hides only
/// obsolete, unprotected projections. A null update placement advances
/// provenance without changing time. The nominal scopes, explicit zone and
/// sampled time support the synchronous recheck before the first write.
typedef _SeriesEditPlan = ({
  ScheduleDefinition next,
  Map<String, QueryRow> rows,
  List<ScheduleSegment> segments,
  int pivotIndex,
  OriginalScheduleSlot? cut,
  int origin,
  _WholeSeriesCut? wholeCut,
  List<_SeriesSlot> affected,
  Set<String> retained,
  Set<String> retiring,
  Map<String, SchedulePlacement?> updating,
  _EditTime time,
  List<_EditNominalScope> nominalScopes,
  String? liveZone,
});

/// One synchronous wall-clock sample. A civil day is present only when the
/// edit relies on floating dates and the caller's explicit date was verified.
typedef _EditTime = ({int instant, int? civilDay});

/// One timed old or replacement nominal interval whose starts can invalidate
/// a plan. The named context belongs to this rule, not to the transaction clock.
typedef _EditNominalScope = ({ScheduleSegment segment, String? zone});

/// One edit's immutable historical prefixes and the replacement's lower fence.
typedef _WholeSeriesCut = ({
  Map<int, String> prefixes,
  String lower,
  String? deviceZone,
});

/// Nominal minute scale for comparing wall coordinates, not UTC timestamps.
const _minutesPerCivilDay = 1440;

/// Bounds the total work spent finding boundaries, including counted SKIP
/// prefixes and dense minute rules across multiple segments.
const _seriesCutBudget = 8192;

/// Shared work cap for a single boundary check, independent of stored rows.
/// Reserve no more than the remaining budget before each recurrence page.
final class _EditBoundaryBudget {
  /// Unspent candidate work, including pages that return no valid slots.
  int _remaining = _seriesCutBudget;

  /// Supplies a bounded page size or rejects work that cannot be proved.
  int get pageSize {
    if (_remaining == 0) {
      throw ScheduleEditFailure(
        ScheduleEditError.budget,
        'The edit exceeds the temporal boundary budget.',
      );
    }
    return _remaining.clamp(1, RecurrenceEngine.maxBudget);
  }

  /// Consumes the actual work reported by a page limited to [pageSize].
  void spend(RecurrencePage page) {
    _remaining -= page.examined;
  }
}

/// Upper bound for occurrence rows examined in a series edit. Larger series
/// fail before any revision is published rather than reconciling a prefix.
const _seriesEditRowLimit = 4096;

/// Upper bound on active edit segments, shared with the materializer.
const _scheduleSegmentLimit = 64;

/// Tests the effective UTC start of a point/range against a sampled [instant].
/// A floating or absent [placement] has no instant to compare; civil editing
/// uses its explicit day separately. Refresh and command paths share equality
/// at the start (not at the end of a range).
bool _timedStartReached(SchedulePlacement? placement, int instant) {
  final start = placement?.startsAt;
  return start != null && start.millisecondsSinceEpoch <= instant;
}

/// Compares scalar row data including durable intent and history flags, not
/// Dart QueryRow identity. Both callers recheck under the write transaction.
bool _sameOccurrenceSnapshot(
  Map<String, QueryRow> current,
  Map<String, QueryRow> before,
) =>
    current.length == before.length &&
    current.entries.every((entry) {
      final previous = before[entry.key]?.data;
      return previous != null &&
          entry.value.data.entries.every(
            (field) => previous[field.key] == field.value,
          );
    });

/// Private editing mechanics on the same connection as materialization.
extension _ScheduleEditing on DriftScheduleRepository {
  /// Converts input and temporal failures without losing machine-readable
  /// reasons. SQL failures remain sanitized by the shared persistence adapter.
  EResultFuture<T> _editAttempt<T>(Future<T> Function() body) => _sql.attempt(
    () async {
      try {
        return await body();
      } on ScheduleTimezoneException catch (error) {
        throw ScheduleEditFailure(ScheduleEditError.timezone, error.toString());
      } on ArgumentError catch (error) {
        throw ScheduleEditFailure(
          ScheduleEditError.invalid,
          error.message.toString(),
        );
      }
    },
  );

  /// Reads the monotonic token from either an active exception or the last
  /// restoration. Zero is reserved for an occurrence that was never edited.
  int _overrideVersion(QueryRow row) =>
      row.readNullable<int>('exception_version') ??
      row.read<int>('restored_exception_version');

  /// Creates the observed command state from one joined occurrence read, so
  /// the active exception and its version cannot come from different snapshots.
  OccurrenceEditState _editState(ScheduleDefinition schedule, QueryRow row) {
    final occurrence = _occurrence(row);
    if (occurrence.scheduleId != schedule.id ||
        occurrence.original == null ||
        row.read<int>('retired') != 0) {
      throw ScheduleEditFailure(
        ScheduleEditError.notFound,
        'The occurrence is not an active slot of this schedule.',
      );
    }
    return OccurrenceEditState(
      schedule: schedule,
      occurrence: occurrence,
      version: _overrideVersion(row),
      exception: _overrideFromRow(row, occurrence),
    );
  }

  /// Confirms [observed] still describes the current occurrence and exception.
  /// Refreshes or completion may change the placement/state independently of
  /// the exception version, so both parts of the observation are checked.
  void _expectObserved(
    OccurrenceEditState observed,
    OccurrenceEditState current,
  ) {
    if (observed.version != current.version ||
        observed.occurrence != current.occurrence) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'The occurrence changed. Reload before editing.',
        occurrenceId: current.occurrence.id,
      );
    }
  }

  /// Blocks single-slot edits that hide or move a historical placement.
  /// Uses the operation's single [time] sample for instant and civil checks.
  void _expectEditable(QueryRow row, ScheduleOccurrence item, _EditTime time) {
    if (_protectedAtDecision(row, item, time)) {
      throw ScheduleEditFailure(
        ScheduleEditError.protected,
        'Started, elapsed, completed, retained or activity-linked occurrences cannot be edited.',
        occurrenceId: item.id,
      );
    }
  }

  /// Combines durable row evidence with temporary eligibility of the exact
  /// observed [item]. Both series decisions and individual commands use
  /// the same owner-scoped edit read and verified [time].
  bool _protectedAtDecision(
    QueryRow row,
    ScheduleOccurrence item,
    _EditTime time,
  ) =>
      _isProtected(row) ||
      row.read<int>('witnessed_move') != 0 ||
      _startedBy(item.placement, time);

  /// Compares the *effective* [placement], never its original nominal key,
  /// to one verified [time]. Ranges become immutable at their beginning;
  /// floating placements remain eligible throughout their own civil day.
  bool _startedBy(SchedulePlacement placement, _EditTime time) {
    if (placement.startsAt != null) {
      return _timedStartReached(placement, time.instant);
    }
    final day = time.civilDay;
    if (day == null) {
      throw ArgumentError(
        'A civil edit date is required for floating occurrences.',
      );
    }
    return placement.civilDay! < day;
  }

  /// Frozen base slots remain immutable even if a later command sees a
  /// rewound clock. A moved occurrence can still have an editable *future
  /// destination*, but restoring it would write into the frozen prefix.
  void _expectMutableNominal(
    ScheduleOccurrence item, {
    required bool historical,
    required bool editsBase,
  }) {
    if (historical && editsBase) {
      throw ScheduleEditFailure(
        ScheduleEditError.protected,
        'The original slot belongs to a frozen historical prefix.',
        occurrenceId: item.id,
      );
    }
  }

  /// Confirms a supplied floating boundary is a real ordinal on the common
  /// civil axis. Omission is checked only when a floating placement is used.
  void _validateEditDay(int? civilToday) {
    const calendar = ScheduleCalendar.gregorian;
    if (civilToday != null &&
        (civilToday < calendar.firstDayNumber ||
            civilToday > calendar.lastDayNumber)) {
      throw ArgumentError(
        'The civil edit date is outside the supported range.',
      );
    }
  }

  /// Samples one clock for both the UTC instant and its presented civil date.
  /// The clock supplies the application's editing-date context (local in
  /// production, explicitly injected in tests), not historical zone evidence.
  /// [civilToday] remains caller-supplied and is never advanced implicitly.
  /// [sample] reuses the preflight instant when the resolved edit scope
  /// reveals a floating move on a timed series. Never resample mid-plan.
  _EditTime _editTime(
    int? civilToday, {
    required bool floating,
    DateTime? sample,
  }) {
    final wall = sample ?? access.clock();
    if (floating) {
      if (civilToday == null) {
        throw ArgumentError(
          'A civil edit date is required for floating occurrences.',
        );
      }
      final today = CivilDate(
        wall.year,
        wall.month,
        wall.day,
      ).dayNumber(ScheduleCalendar.gregorian);
      if (civilToday != today) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'The civil edit date changed. Refresh the edit before trying again.',
        );
      }
    }
    return (
      instant: wall.millisecondsSinceEpoch,
      civilDay: floating ? civilToday : null,
    );
  }

  /// Samples time after awaited state checks at preview or write decision.
  /// A reversed wall clock is not grounds to unprotect history. The caller
  /// completes the temporal check synchronously before returning or writing.
  _EditTime _writeTime(_EditTime planned) {
    final fresh = _editTime(
      planned.civilDay,
      floating: planned.civilDay != null,
    );
    if (fresh.instant < planned.instant) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'The edit clock moved backwards. Refresh the edit.',
      );
    }
    return fresh;
  }

  /// Captures a named device zone only when the requested timing needs one.
  /// The pure resolver performs exact lookup, DST and coverage validation.
  Future<String?> _zoneFor(ScheduleTime? time) async {
    if (time?.zoneMode != ScheduleZoneMode.device) return null;
    final provider = _deviceZone;
    if (provider == null) {
      throw const ScheduleTimezoneException(
        null,
        'Device timezone discovery is unavailable.',
      );
    }
    return provider.capture();
  }

  /// Confirms the OS name did not change during preflight. There is no shared
  /// OS/SQLite transaction, so platform reads must stay outside the write.
  Future<void> _verifyEditZone(ScheduleTime? time, String? zone) async {
    if (zone != null && zone != await _zoneFor(time)) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'The device timezone changed. Retry the edit.',
      );
    }
  }

  /// Resolves the temporal [slot] using [rule] and one captured [zone].
  SchedulePlacement _resolveEdit(
    OriginalScheduleSlot slot,
    RecurrenceRule rule,
    String? zone,
  ) => ScheduleTemporalResolver(
    timezones: _timezones,
    deviceTimezoneId: zone,
  ).resolve(slot, rule);

  /// Rejects a proposed placement that would write into elapsed history.
  void _checkEditDestination(
    SchedulePlacement placement,
    _EditTime time,
    String id,
  ) {
    if (_startedBy(placement, time)) {
      throw ScheduleEditFailure(
        ScheduleEditError.protected,
        'The edited placement must not be elapsed.',
        occurrenceId: id,
      );
    }
  }

  /// Atomically changes an explicit exception or restores the current base
  /// placement. Calculation and OS lookups precede the write transaction;
  /// revision, owner, token and newly protected links are checked again inside.
  EResultFuture<OccurrenceEditState> _applyOccurrenceEdit(
    OccurrenceEditState observed,
    OccurrenceEditAction action,
    ScheduleDestination? destination,
    int? civilToday,
  ) => _editAttempt(() async {
    _validateEditDay(civilToday);
    if ((action == OccurrenceEditAction.move) != (destination != null)) {
      throw ArgumentError('Only a move requires a destination.');
    }
    final owner = access.owner;
    final schedule = await _checked(owner, observed.schedule, current: true);
    await access.validateScheduleExecution(schedule.id);
    final id = observed.occurrence.id;
    final originalRow = await _loadOccurrence(owner, id);
    final current = _editState(schedule, originalRow);
    _expectObserved(observed, current);
    final original = current.occurrence.original!;
    final segments = await _editSegments(owner, schedule.id);
    final matches = segments
        .where((segment) => segment.contains(original))
        .toList();
    if (matches.length != 1) {
      throw ScheduleEditFailure(
        ScheduleEditError.ambiguous,
        'The original slot has no unique effective revision.',
        occurrenceId: id,
      );
    }
    final segment = matches.single;
    final base = segment.definition;
    final restoring = action == OccurrenceEditAction.restore;
    if (restoring && current.exception == null) {
      throw ArgumentError('There is no active exception to restore.');
    }
    _expectMutableNominal(
      current.occurrence,
      historical: segment.historical,
      editsBase: restoring || current.exception?.destination == null,
    );
    final rule = switch (action) {
      OccurrenceEditAction.move => RecurrenceRule.once(
        calendar: destination!.calendar,
        anchor: destination.date,
        time: destination.time,
      ),
      OccurrenceEditAction.restore => base.rule,
      OccurrenceEditAction.skip => null,
    };
    final planned = _editTime(
      civilToday,
      floating:
          current.occurrence.placement.shape == ScheduleShape.date ||
          rule?.time.shape == ScheduleShape.date,
    );
    _expectEditable(originalRow, current.occurrence, planned);
    if (restoring &&
        !RecurrenceEngine.ranks(base.rule, [original]).containsKey(original)) {
      throw ScheduleEditFailure(
        ScheduleEditError.ambiguous,
        'The effective rule no longer produces the original slot.',
        occurrenceId: id,
      );
    }
    // The destination is only used to resolve time. Both moves and restores
    // write to the existing occurrence ID and keep its original nominal key.
    final temporalSlot = destination == null
        ? original
        : OriginalScheduleSlot(
            originRevision: original.originRevision,
            calendar: destination.calendar,
            date: destination.date,
            minuteOfDay: destination.time.minuteOfDay,
          );
    final zone = await _zoneFor(rule?.time);
    final placement = rule == null
        ? null
        : _resolveEdit(temporalSlot, rule, zone);
    if (placement != null) _checkEditDestination(placement, planned, id);
    await _verifyEditZone(rule?.time, zone);

    return _sql.transaction(() async {
      _expectEditOwner(owner);
      await _checked(owner, schedule, current: true);
      await access.validateScheduleExecution(schedule.id);
      final row = await _loadOccurrence(owner, id);
      final latest = _editState(schedule, row);
      _expectObserved(observed, latest);
      if (placement != null) {
        await ReminderSettingsSql(_sql)
            .checkPlacement(owner, schedule.id, id, placement.shape);
      }
      _expectEditOwner(owner);
      final time = _writeTime(planned);
      _expectEditable(row, latest.occurrence, time);
      if (placement != null) _checkEditDestination(placement, time, id);
      final version = latest.version + 1;
      if (restoring) {
        // The occurrence's tombstone advances the token before we remove the
        // active exception. A failure at either statement rolls both back.
        final updated = await _sql.write(
          '''UPDATE scheduled_occurrences SET schedule_revision=?, shape=?, civil_day=?,
            start_ms=?, end_ms=?, resolved_timezone=?, restored_exception_version=?
            WHERE owner_id=? AND id=?''',
          [base.revision, ..._placement(placement!), version, owner, id],
          {'scheduled_occurrences'},
        );
        final removed = await _sql.write(
          '''DELETE FROM schedule_exceptions WHERE owner_id=? AND schedule_id=?
            AND nominal_key=? AND version=?''',
          [owner, schedule.id, original.key, latest.version],
          {'schedule_exceptions'},
        );
        if (updated != 1 || removed != 1) {
          throw ScheduleEditFailure(
            ScheduleEditError.stale,
            'The override changed before restoration.',
            occurrenceId: id,
          );
        }
      } else {
        await _writeOverride(
          owner,
          latest.occurrence,
          version,
          destination,
          placement,
        );
      }
      final saved = await _loadOccurrence(owner, id);
      _expectEditOwner(owner);
      return _editState(schedule, saved);
    });
  });

  /// Refuses to publish an edit after the selected profile has changed.
  void _expectEditOwner(String owner) {
    if (access.owner != owner) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'The local profile changed. Retry the edit.',
      );
    }
  }

  /// Computes an exact suffix preview from the selected segment's anchored
  /// valid-slot rank. Manually skipped/moved slots count, invalid SKIP dates
  /// do not, and a converted inclusive end preserves its absolute civil day.
  EResultFuture<ScheduleSplitPreview> _previewFuture(
    ScheduleDefinition observed,
    String id,
    RecurrenceRule replacement,
    bool inherit,
    int? civilToday,
  ) => _editAttempt(() async {
    final owner = access.owner;
    final schedule = await _checked(owner, observed, current: true);
    final cut = _editState(schedule, await _loadOccurrence(owner, id));
    final slot = cut.occurrence.original!;
    final segments = await _editSegments(owner, schedule.id);
    final matching = segments
        .where((segment) => segment.contains(slot))
        .toList();
    if (matching.length != 1) {
      throw ScheduleEditFailure(
        ScheduleEditError.ambiguous,
        'The split does not identify a unique effective segment.',
        occurrenceId: id,
      );
    }
    final old = matching.single.definition.rule;
    if (old.frequency == null) {
      throw ArgumentError('Only a recurring series can be split.');
    }
    final rank = RecurrenceEngine.ranks(old, [slot])[slot];
    if (rank == null) {
      throw ScheduleEditFailure(
        ScheduleEditError.ambiguous,
        'The split is not admitted by its effective rule.',
        occurrenceId: id,
      );
    }
    final oldCount = old.occurrenceLimit;
    final remaining = oldCount == null ? null : oldCount - rank;
    final oldEnd = old.inclusiveEndDate;
    final end = inherit && oldEnd != null
        ? replacement.calendar.dateFromDayNumber(oldEnd.dayNumber(old.calendar))
        : (inherit ? null : replacement.inclusiveEndDate);
    final count = inherit ? remaining : replacement.occurrenceLimit;
    if (replacement.frequency == null &&
        inherit &&
        (count != null || end != null)) {
      throw ArgumentError(
        'Choose an explicit once-only replacement without inherited termination.',
      );
    }
    final sameSequence = replacement.hasSameSequence(old);
    // Keep an explicitly rebased count exactly representable on web as well.
    if (!inherit &&
        sameSequence &&
        count != null &&
        count > 9007199254740991 - rank) {
      throw ArgumentError(
        'The suffix count is too large for the anchored series.',
      );
    }
    final storedCount = count == null || !sameSequence ? count : rank + count;
    final rule = replacement.frequency == null
        ? replacement
        : replacement.withTermination(count: storedCount, end: end);
    // Validate the entire proposal, not just its adjusted termination.
    // Replan on confirmation: this read-only result cannot authorize writes.
    final plan = await _planSeriesEdit(
      owner,
      schedule,
      rule,
      id,
      cut,
      civilToday,
      true,
      null,
    );
    _expectEditOwner(owner);
    await _checked(owner, schedule, current: true);
    if (!_sameOccurrenceSnapshot(
      await _seriesRows(owner, schedule.id),
      plan.rows,
    )) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'Occurrences changed while previewing the edit. Reload before editing.',
      );
    }
    _expectObserved(
      cut,
      _editState(schedule, await _loadOccurrence(owner, id)),
    );
    _expectEditOwner(owner);
    _checkSeriesDecision(plan, _writeTime(plan.time));
    return ScheduleSplitPreview(
      cut: cut,
      rule: rule,
      suffixCount: count,
      confirmationToken: _splitToken(plan),
    );
  });

  /// Fingerprints the suffix [plan] for optimistic comparison, not authorization.
  /// Preview and confirmation use the planner's adjusted, anchor-relative rule:
  /// identical cached row actions need not imply identical future recurrence.
  /// The original cut key includes its origin revision, calendar and coordinate.
  /// Changes to intent, cut, or affected state require a new preview; owner and
  /// revision checks and the final transaction remain independently necessary.
  String _splitToken(_SeriesEditPlan plan) {
    final affected = plan.affected.toList()
      ..sort((a, b) => a.item.id.compareTo(b.item.id));
    final payload = jsonEncode([
      _definitionValue(plan.next),
      plan.cut!.key,
      plan.time.civilDay,
      plan.liveZone,
      for (final entry in affected)
        [
          for (final key in (entry.row.data.keys.toList()..sort()))
            entry.row.data[key],
          plan.retained.contains(entry.item.id),
          plan.retiring.contains(entry.item.id),
          plan.updating.containsKey(entry.item.id),
          if (plan.updating[entry.item.id] case final placement?)
            _placement(placement),
        ],
    ]);
    return const Uuid().v5(Namespace.url.value, 'zamaan:split:v2:$payload');
  }

  /// Produces a read-only whole-series proposal with the same planner used by
  /// direct edits. Revision and bounded row checks bracket the awaited work;
  /// the transaction will repeat them at confirmation, not trust this read.
  EResultFuture<ScheduleWholePreview> _previewWhole(
    ScheduleDefinition observed,
    RecurrenceRule replacement,
    int? civilToday,
    String? historicalDeviceZone,
  ) => _editAttempt(() async {
    final owner = access.owner;
    final current = await _checked(owner, observed, current: true);
    final plan = await _planSeriesEdit(
      owner,
      current,
      replacement,
      null,
      null,
      civilToday,
      true,
      historicalDeviceZone,
    );
    _expectEditOwner(owner);
    if (!_sameOccurrenceSnapshot(
      await _seriesRows(owner, current.id),
      plan.rows,
    )) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'Occurrences changed while previewing the edit. Reload before editing.',
      );
    }
    await _checked(owner, current, current: true);
    _expectEditOwner(owner);
    _checkSeriesDecision(plan, _writeTime(plan.time));
    return ScheduleWholePreview(
      schedule: current,
      rule: replacement,
      civilToday: civilToday,
      historicalDeviceZone: historicalDeviceZone,
      liveDeviceZone: plan.liveZone,
      sampledAtMs: plan.time.instant,
      retainedCount: plan.retained.length,
      retiringCount: plan.retiring.length,
      updatingCount: plan.updating.length,
      confirmationToken: _wholeToken(plan, plan.time.instant, civilToday),
    );
  });

  /// Canonical scalar rule encoding mirrors the persisted fields. In particular,
  /// weekday iteration order is irrelevant, but original anchor, calendar,
  /// termination, shape and zone intent must all bind to confirmation.
  List<Object?> _ruleValue(RecurrenceRule rule) => [
    rule.calendar.name,
    rule.anchor.coordinate,
    rule.frequency?.name,
    rule.interval,
    rule.intervalUnit?.name,
    rule.time.shape.name,
    ..._timing(rule.time),
    rule.weekdays.toList()..sort(),
    rule.invalidDatePolicy?.name,
    rule.occurrenceLimit,
    rule.inclusiveEndDate?.coordinate,
  ];

  /// Encodes the schedule identity and revision together with its exact rule.
  List<Object?> _definitionValue(ScheduleDefinition definition) => [
    definition.ownerId,
    definition.id,
    definition.target.kind.name,
    definition.target.id,
    definition.revision,
    _ruleValue(definition.rule),
  ];

  /// Encodes an effective segment including the historical projection context.
  List<Object?> _wholeSegmentValue(ScheduleSegment segment) => [
    _definitionValue(segment.definition),
    segment.originRevision,
    segment.replacesRevision,
    segment.lowerSlot,
    segment.upperSlot,
    segment.historical,
    segment.historicalDeviceZone,
  ];

  /// Fingerprints the bounded whole-series plan, including cold-cache fences
  /// and nominal scopes (not represented by a row-only suffix token). All
  /// unordered collections are sorted, so SQL iteration order is immaterial.
  /// Bind the original preview sample, not the newly sampled confirmation
  /// clock: eligibility and boundary changes are compared separately.
  String _wholeToken(_SeriesEditPlan plan, int sampledAtMs, int? civilToday) {
    final cut = plan.wholeCut!;
    final rowIds = plan.rows.keys.toList()..sort();
    final affected = plan.affected.toList()
      ..sort((a, b) => a.item.id.compareTo(b.item.id));
    final revisions = cut.prefixes.keys.toList()..sort();
    final updatingIds = plan.updating.keys.toList()..sort();
    final payload = jsonEncode([
      _definitionValue(plan.next),
      sampledAtMs,
      civilToday,
      plan.time.civilDay,
      plan.liveZone,
      plan.pivotIndex,
      plan.origin,
      cut.lower,
      cut.deviceZone,
      [
        for (final revision in revisions) [revision, cut.prefixes[revision]],
      ],
      [for (final segment in plan.segments) _wholeSegmentValue(segment)],
      [
        for (final scope in plan.nominalScopes)
          [_wholeSegmentValue(scope.segment), scope.zone],
      ],
      [
        for (final id in rowIds)
          [
            id,
            for (final key in (plan.rows[id]!.data.keys.toList()..sort()))
              [key, plan.rows[id]!.data[key]],
          ],
      ],
      [
        for (final entry in affected) [entry.item.id, entry.frozenPrefix],
      ],
      plan.retained.toList()..sort(),
      plan.retiring.toList()..sort(),
      [
        for (final id in updatingIds)
          [
            id,
            if (plan.updating[id] case final placement?) _placement(placement),
          ],
      ],
    ]);
    return const Uuid().v5(Namespace.url.value, 'zamaan:whole:v1:$payload');
  }

  /// Compares the exact preview with the newly planned whole-series edit.
  /// A rewind across the preview sample is stale even when the row set is
  /// empty. Check uncached nominal starts since that sample as well as the
  /// actual planned fences. The existing transaction guard then protects the
  /// interval between this replan and SQLite's final decision sample.
  void _expectWholePreview(ScheduleWholePreview preview, _SeriesEditPlan plan) {
    if (plan.time.instant < preview.sampledAtMs ||
        plan.liveZone != preview.liveDeviceZone ||
        plan.retained.length != preview.retainedCount ||
        plan.retiring.length != preview.retiringCount ||
        plan.updating.length != preview.updatingCount ||
        _wholeToken(plan, preview.sampledAtMs, preview.civilToday) !=
            preview.confirmationToken) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'The proposed whole-series edit changed. Preview the edit again.',
      );
    }
    if (plan.time.instant == preview.sampledAtMs) return;
    final budget = _EditBoundaryBudget();
    for (final scope in plan.nominalScopes) {
      if (_hasNominalStart(
        scope,
        preview.sampledAtMs,
        plan.time.instant,
        budget,
      )) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'A nominal occurrence started after the preview. Preview the edit again.',
        );
      }
    }
  }

  /// Requires a trustworthy timeline and reads one overflow sentinel.
  Future<List<ScheduleSegment>> _editSegments(String owner, String id) async {
    final segments = await _segments(
      owner,
      id,
      limit: _scheduleSegmentLimit + 1,
    );
    if (segments.isEmpty) {
      throw ScheduleEditFailure(
        ScheduleEditError.ambiguous,
        'Legacy schedule requires reconciliation.',
      );
    }
    if (segments.length > _scheduleSegmentLimit) {
      throw ScheduleEditFailure(
        ScheduleEditError.budget,
        'The edit exceeds the segment budget.',
      );
    }
    return segments;
  }

  /// Reads active projections, including hidden skips and linked/elapsed rows.
  /// Retired projections already have no effective placement to reconcile.
  Future<Map<String, QueryRow>> _seriesRows(String owner, String id) async {
    final rows = await _sql.select(
      '${DriftScheduleRepository._editOccurrences} WHERE x.owner_id=? AND x.schedule_id=? AND x.retired=0 LIMIT ?',
      [owner, id, _seriesEditRowLimit + 1],
    ).get();
    if (rows.length > _seriesEditRowLimit) {
      throw ScheduleEditFailure(
        ScheduleEditError.budget,
        'The series exceeds the edit projection budget.',
      );
    }
    return {for (final row in rows) row.read<String>('id'): row};
  }

  /// Returns the affected suffix (or entire timeline). Cut membership uses
  /// original coordinates, never the projected UTC instant or move destination.
  List<_SeriesSlot> _affectedSlots(
    Iterable<QueryRow> rows,
    List<ScheduleSegment> segments,
    int pivot,
    OriginalScheduleSlot? cut,
    _WholeSeriesCut? wholeCut,
  ) {
    final affected = <_SeriesSlot>[];
    for (final row in rows) {
      final item = _occurrence(row);
      final slot = item.original;
      final index = slot == null
          ? -1
          : segments.indexWhere((segment) => segment.contains(slot));
      if (index < 0) {
        throw ScheduleEditFailure(
          ScheduleEditError.ambiguous,
          'Cannot locate the original occurrence in the effective timeline.',
          occurrenceId: item.id,
        );
      }
      if (index < pivot ||
          (index == pivot &&
              cut != null &&
              slot!.coordinate.compareTo(cut.coordinate) < 0)) {
        continue;
      }
      final segment = segments[index];
      final upper = wholeCut?.prefixes[segment.definition.revision];
      // These occurrences belong to a frozen prefix by original coordinate,
      // whether or not a materialized row existed when that prefix was cut.
      final frozenPrefix =
          segment.historical ||
          (upper != null && slot!.coordinate.compareTo(upper) < 0);
      // The segment already protects a base or hidden skip. Only a move
      // can remain independently editable at a future effective placement.
      if (frozenPrefix &&
          row.readNullable<String>('exception_kind') != 'move') {
        continue;
      }
      affected.add((
        row: row,
        item: item,
        segment: segment,
        frozenPrefix: frozenPrefix,
      ));
    }
    return affected;
  }

  /// Anchor coordinate in the rule's original calendar and temporal shape.
  String _anchorSlot(RecurrenceRule rule) =>
      _slotCoordinate(rule.anchor, rule.time.minuteOfDay);

  /// Formats a lexical bound in precisely the same order as original keys.
  String _slotCoordinate(CivilDate date, int? minute) =>
      '${date.coordinate}/${minute?.toString().padLeft(4, '0') ?? 'date'}';

  /// Floors an epoch quantity rather than truncating negative timestamps.
  int _floor(int value, int unit) => (value - value % unit) ~/ unit;

  /// Converts an anchored civil coordinate to a sortable wall-minute index.
  int _anchorMinute(RecurrenceRule rule) =>
      rule.anchor.dayNumber(rule.calendar) * _minutesPerCivilDay +
      (rule.time.minuteOfDay ?? 0);

  /// Conservative check used to avoid querying the platform for rules whose
  /// earliest wall coordinate is certainly after the edit instant.
  bool _needsCutZone(RecurrenceRule rule, int now) =>
      rule.time.zoneMode == ScheduleZoneMode.device &&
      _anchorMinute(rule) <=
          _floor(
            now + _OccurrenceMaterialization._offsetLimit,
            Duration.millisecondsPerMinute,
          );

  /// Older device history cannot be classified with an unrelated live zone.
  /// Only omit explicit context if even the earliest eligible nominal minute
  /// is certainly future under the maximum supported offset.
  bool _mayHaveDeviceHistory(ScheduleSegment segment, int now) {
    final rule = segment.definition.rule;
    if (!_needsCutZone(rule, now)) return false;
    final lower = segment.lowerSlot;
    if (lower == null) return true;
    return _timedBound(lower, rule.calendar) <=
        _floor(
          now + _OccurrenceMaterialization._offsetLimit,
          Duration.millisecondsPerMinute,
        );
  }

  /// Converts a timed nominal fence to a conservative wall-minute bound.
  /// The exclusive successor marker is enforced by segment membership later.
  int _timedBound(String coordinate, ScheduleCalendar calendar) {
    final parts = coordinate.split('/');
    final day = _date(parts.first).dayNumber(calendar, clamp: true);
    final minute = int.parse(parts.last.replaceAll('~', ''));
    return day * _minutesPerCivilDay + minute;
  }

  /// Restricts the existing timeline to the interval actually being edited.
  /// Frozen prefixes stay outside the guard even if the clock later moves.
  Iterable<ScheduleSegment> _editedNominalSegments(
    List<ScheduleSegment> segments,
    int pivotIndex,
    OriginalScheduleSlot? cut,
    _WholeSeriesCut? wholeCut,
  ) sync* {
    for (final segment in segments.skip(cut == null ? 0 : pivotIndex)) {
      if (segment.historical) continue;
      final lower =
          wholeCut?.prefixes[segment.definition.revision] ??
          (cut != null && segment == segments[pivotIndex]
              ? cut.coordinate
              : segment.lowerSlot);
      final upper = segment.upperSlot;
      if (lower != null && upper != null && lower.compareTo(upper) >= 0) {
        continue;
      }
      yield ScheduleSegment(
        definition: segment.definition,
        originRevision: segment.originRevision,
        lowerSlot: lower,
        upperSlot: upper,
      );
    }
  }

  /// Finds a scoped nominal start in the UTC interval ([after], [through]],
  /// or anywhere through [through] for a split's preflight. Converts that
  /// interval to a conservative minute window using IANA offset extrema,
  /// then uses the existing resolver (including gap shifts) to decide exactly.
  /// No materialized rows, live timezone calls, or arbitrary time allowance
  /// participate in this check. [boundaryBudget] bounds even empty counted-SKIP pages.
  bool _hasNominalStart(
    _EditNominalScope scope,
    int? after,
    int through,
    _EditBoundaryBudget boundaryBudget,
  ) {
    final segment = scope.segment;
    final rule = segment.definition.rule;
    if (rule.time.shape == ScheduleShape.date) return false;
    final id = rule.time.zoneMode == ScheduleZoneMode.device
        ? scope.zone
        : rule.time.timezoneId;
    final offsets = id == null ? null : _timezones.lookup(id);
    const envelope = _OccurrenceMaterialization._offsetLimit;
    const minuteMs = Duration.millisecondsPerMinute;
    final min = offsets?.minOffsetMillis ?? -envelope;
    final max = offsets?.maxOffsetMillis ?? envelope;
    if (min < -envelope || max > envelope) {
      throw ScheduleTimezoneException(
        id,
        'The edit cannot verify the timezone offset range.',
      );
    }
    var lower = _anchorMinute(rule);
    if (segment.lowerSlot case final bound?) {
      final minute = _timedBound(bound, rule.calendar);
      if (minute > lower) lower = minute;
    }
    if (after != null) {
      final earliest = _floor(after + min, minuteMs) + 1;
      if (earliest > lower) lower = earliest;
    }
    var upper = (rule.calendar.lastDayNumber + 1) * _minutesPerCivilDay;
    if (segment.upperSlot case final bound?) {
      // Include the boundary minute; contains() handles its lexical marker.
      final minute = _timedBound(bound, rule.calendar) + 1;
      if (minute < upper) upper = minute;
    }
    final latest = _floor(through + max, minuteMs) + 1;
    if (latest < upper) upper = latest;
    if (lower >= upper) return false;

    RecurrenceCursor? cursor;
    do {
      final page = RecurrenceEngine.generate(
        rule: rule,
        originRevision: segment.originRevision,
        fromDay: _floor(lower, _minutesPerCivilDay),
        fromMinute: lower % _minutesPerCivilDay,
        untilDay: _floor(upper, _minutesPerCivilDay),
        untilMinute: upper % _minutesPerCivilDay,
        budget: boundaryBudget.pageSize,
        after: cursor,
      );
      boundaryBudget.spend(page);
      cursor = page.next;
      for (final slot in page.slots.where(segment.contains)) {
        // A whole edit may initially need no live or historical context for
        // its certainly future device scopes. A later possible crossing
        // invalidates that plan; today's device zone cannot prove its past.
        if (offsets == null) {
          throw ScheduleEditFailure(
            ScheduleEditError.stale,
            'The edit can no longer prove its nominal start boundary. Refresh the edit.',
          );
        }
        final start = _resolveEdit(
          slot,
          rule,
          scope.zone,
        ).startsAt!.millisecondsSinceEpoch;
        if ((after == null || start > after) && start <= through) return true;
      }
    } while (cursor != null);
    return false;
  }

  /// Tests nominal membership before an exclusive absolute civil [day].
  /// Both bounds remain civil: a date-only slot never acquires an instant.
  /// The shared [boundaryBudget] charges even empty recurrence pages.
  bool _hasSlotBeforeDay(
    ScheduleSegment segment,
    int day,
    _EditBoundaryBudget boundaryBudget,
  ) {
    final rule = segment.definition.rule;
    var lower = rule.anchor.dayNumber(rule.calendar);
    if (segment.lowerSlot case final bound?) {
      final day = _date(bound.split('/').first)
          .dayNumber(rule.calendar, clamp: true);
      if (day > lower) lower = day;
    }
    var upper = day.clamp(
      rule.calendar.firstDayNumber,
      rule.calendar.lastDayNumber + 1,
    );
    if (segment.upperSlot case final bound?) {
      final day = _date(bound.split('/').first)
          .dayNumber(rule.calendar, clamp: true);
      if (day + 1 < upper) upper = day + 1;
    }
    if (lower >= upper) return false;
    RecurrenceCursor? cursor;
    do {
      final page = RecurrenceEngine.generate(
        rule: rule,
        originRevision: segment.originRevision,
        fromDay: lower,
        untilDay: upper,
        budget: boundaryBudget.pageSize,
        after: cursor,
      );
      boundaryBudget.spend(page);
      cursor = page.next;
      if (page.slots.any(segment.contains)) return true;
    } while (cursor != null);
    return false;
  }

  /// Validates exactly the planned nominal fences, retention and placement
  /// changes at preview or transaction decision. If a move has started in
  /// the interim, reject rather than silently changing the approved plan.
  void _checkSeriesDecision(_SeriesEditPlan plan, _EditTime time) {
    _checkNominalTransition(plan, time);
    for (final entry in plan.affected) {
      final id = entry.item.id;
      if (!plan.retained.contains(id) &&
          _startedBy(entry.item.placement, time)) {
        throw ScheduleEditFailure(
          ScheduleEditError.protected,
          'An occurrence elapsed while planning the edit.',
          occurrenceId: id,
        );
      }
      final placement = plan.updating[id];
      if (placement != null) _checkEditDestination(placement, time, id);
    }
  }

  /// Rejects expired old or replacement nominal scopes without rewriting the
  /// plan. Runs synchronously from the fresh decision sample, before writes.
  void _checkNominalTransition(_SeriesEditPlan plan, _EditTime fresh) {
    if (fresh.instant == plan.time.instant) return;
    final boundaryBudget = _EditBoundaryBudget();
    for (final scope in plan.nominalScopes) {
      if (_hasNominalStart(
        scope,
        plan.time.instant,
        fresh.instant,
        boundaryBudget,
      )) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'A nominal occurrence started while preparing the edit. Refresh the edit.',
        );
      }
    }
  }

  /// Finds the first editable nominal region using [now] for timed starts or
  /// [civilToday] for floating days. Start thresholds protect started ranges
  /// just as materialization does. Bounds are on original coordinates, not
  /// edited placements, and CLAMP retains its unclamped coordinate.
  ///
  /// Only the bounded maximum-offset band can disagree with nominal order.
  /// If a transition actually interleaves future and started slots in this
  /// band, a single original-coordinate cut cannot express the result.
  /// Reject that edit rather than lose or rewrite one side of the transition.
  String _historyFence(
    ScheduleSegment segment,
    int now,
    int? civilToday,
    String? deviceZone,
    _EditBoundaryBudget boundaryBudget,
  ) {
    final rule = segment.definition.rule;
    final calendar = rule.calendar;
    final anchor = _anchorSlot(rule);
    if (rule.time.shape == ScheduleShape.date) {
      if (civilToday == null) {
        throw ArgumentError(
          'A civil edit date is required for floating occurrences.',
        );
      }
      if (civilToday <= rule.anchor.dayNumber(calendar)) return anchor;
      // An exclusive fence just beyond the final nominal day (including
      // CLAMP coordinates) can still be decoded as a supported civil year.
      if (civilToday > calendar.lastDayNumber) {
        return '${CivilDate(calendar.lastYear, 12, 31).coordinate}/date~';
      }
      return _slotCoordinate(calendar.dateFromDayNumber(civilToday), null);
    }

    const minuteMs = Duration.millisecondsPerMinute;
    const envelope = _OccurrenceMaterialization._offsetLimit;
    final anchorMinute = _anchorMinute(rule);
    if (anchorMinute > _floor(now + envelope, minuteMs)) return anchor;
    final id = rule.time.zoneMode == ScheduleZoneMode.device
        ? deviceZone
        : rule.time.timezoneId;
    final rules = id == null ? null : _timezones.lookup(id);
    if (rules == null ||
        rules.minOffsetMillis < -envelope ||
        rules.maxOffsetMillis > envelope) {
      throw ScheduleTimezoneException(
        id,
        'A supported named timezone is required for the edit boundary.',
      );
    }

    // Both genuine and gap-shifted starts equal wall time minus a known
    // offset. Outside this band, no timezone lookup is needed per candidate.
    final earliest = _floor(now + rules.minOffsetMillis, minuteMs) + 1;
    final latest = _floor(now + rules.maxOffsetMillis, minuteMs) + 1;
    final end = (calendar.lastDayNumber + 1) * _minutesPerCivilDay;
    if (latest <= anchorMinute) return anchor;
    if (earliest >= end) {
      return '${CivilDate(calendar.lastYear, 12, 31).coordinate}/1439~';
    }
    final start = earliest.clamp(anchorMinute, end);
    final stop = latest.clamp(start, end);
    final firstDay = _floor(start, _minutesPerCivilDay);
    // If the earliest minute follows a clamped month-end candidate, the
    // actual civil date sorts *before* that candidate's original day. Probe
    // one minute earlier and put the fence after its actual nominal key.
    final monthStep =
        rule.frequency == RecurrenceFrequency.monthly ||
        rule.frequency == RecurrenceFrequency.yearly ||
        rule.intervalUnit == RecurrenceStepUnit.months ||
        rule.intervalUnit == RecurrenceStepUnit.years;
    final scanFrom =
        (monthStep && rule.invalidDatePolicy == InvalidDatePolicy.clamp
                ? firstDay * _minutesPerCivilDay
                : start - 1)
            .clamp(anchorMinute, end);
    var fence = _slotCoordinate(
      calendar.dateFromDayNumber(firstDay),
      start % _minutesPerCivilDay,
    );
    OriginalScheduleSlot? firstFuture;
    RecurrenceCursor? cursor;
    do {
      final page = RecurrenceEngine.generate(
        rule: rule,
        originRevision: segment.originRevision,
        fromDay: _floor(scanFrom, _minutesPerCivilDay),
        fromMinute: scanFrom % _minutesPerCivilDay,
        untilDay: _floor(stop, _minutesPerCivilDay),
        untilMinute: stop % _minutesPerCivilDay,
        budget: boundaryBudget.pageSize,
        after: cursor,
      );
      boundaryBudget.spend(page);
      cursor = page.next;
      for (final slot in page.slots.where(segment.contains)) {
        final start = _resolveEdit(slot, rule, deviceZone).startsAt!;
        if (start.millisecondsSinceEpoch > now) {
          firstFuture ??= slot;
        } else {
          if (firstFuture != null) {
            throw ScheduleEditFailure(
              ScheduleEditError.ambiguous,
              'A timezone transition interleaves elapsed and future slots. Use an explicit later split.',
            );
          }
          if (slot.coordinate.compareTo(fence) >= 0) {
            fence = '${slot.coordinate}~';
          }
        }
      }
    } while (cursor != null);
    return firstFuture?.coordinate ?? fence;
  }

  /// Rejects a different original sequence that would backfill a frozen
  /// interval after a rewind. Same-origin cuts use the exact persisted key
  /// instead. [replacement] already excludes its own elapsed slots.
  /// Timed starts compare as instants; mixed/floating scopes cannot infer
  /// a historical device offset and must prove separation in civil days.
  void _checkFrozenOverlap(
    ScheduleSegment frozen,
    ScheduleSegment replacement,
    int now,
    int? civilToday,
    String? liveZone,
    _EditBoundaryBudget budget,
  ) {
    final end = frozen.upperSlot!;
    final oldRule = frozen.definition.rule;
    final coordinate = end.split('/').first;
    final endDay = _date(coordinate).dayNumber(oldRule.calendar, clamp: true);
    final bool overlaps;
    if (oldRule.time.shape == ScheduleShape.date) {
      final exclusive = endDay + (end.endsWith('~') ? 1 : 0);
      if (civilToday != null && civilToday >= exclusive) return;
      overlaps = _hasSlotBeforeDay(replacement, exclusive, budget);
    } else {
      final oldZone = frozen.historicalDeviceZone ?? oldRule.time.timezoneId;
      final rules = oldZone == null ? null : _timezones.lookup(oldZone);
      if (rules == null) {
        throw ScheduleTimezoneException(
          oldZone,
          'Missing frozen projection context.',
        );
      }
      // This is an upper bound, not a reconstruction of the decision time.
      // Original-minute fences are exclusive, except for the "~" successor.
      final lastMinute =
          _timedBound(end, oldRule.calendar) - (end.endsWith('~') ? 0 : 1);
      final through =
          lastMinute * Duration.millisecondsPerMinute - rules.minOffsetMillis;
      if (now >= through ||
          _historyFence(
                frozen,
                now,
                civilToday,
                oldZone,
                budget,
              ).compareTo(end) >=
              0) {
        return;
      }
      overlaps = replacement.definition.rule.time.shape == ScheduleShape.date
          ? _hasSlotBeforeDay(replacement, endDay + 1, budget)
          : _hasNominalStart(
              (segment: replacement, zone: liveZone),
              now,
              through,
              budget,
            );
    }
    if (overlaps) {
      throw ScheduleEditFailure(
        ScheduleEditError.ambiguous,
        'The replacement would overlap a frozen historical interval. Choose a later split.',
      );
    }
  }

  /// Finds all historical prefixes independently of stored occurrences.
  /// The new definition retains its anchor and count; the lower fence limits
  /// which valid nominal slots are edited, never how the rule is counted.
  _WholeSeriesCut _planWholeCut(
    List<ScheduleSegment> segments,
    ScheduleSegment replacement,
    int now,
    int? civilToday,
    String? deviceZone,
    String? historicalDeviceZone,
  ) {
    final boundaryBudget = _EditBoundaryBudget();
    final prefixes = <int, String>{};
    var lower = _historyFence(
      replacement,
      now,
      civilToday,
      deviceZone,
      boundaryBudget,
    );
    for (final segment in segments) {
      if (segment.historical) {
        // An existing frozen prefix never inherits a new device snapshot.
        final end = segment.upperSlot;
        if (segment.originRevision == replacement.originRevision &&
            end != null &&
            end.compareTo(lower) > 0) {
          lower = end;
        }
        continue;
      }
      if (segment.definition.rule.time.zoneMode == ScheduleZoneMode.device &&
          !_mayHaveDeviceHistory(segment, now)) {
        continue;
      }
      if (segment.definition.rule.time.zoneMode == ScheduleZoneMode.device &&
          historicalDeviceZone == null) {
        throw const ScheduleTimezoneException(
          null,
          'Choose an explicit named timezone for uncached follow-device history.',
        );
      }
      final computed = _historyFence(
        segment,
        now,
        civilToday,
        historicalDeviceZone,
        boundaryBudget,
      );
      if (segment.originRevision == replacement.originRevision &&
          (segment.definition.rule.time != replacement.definition.rule.time ||
              historicalDeviceZone != null &&
                  historicalDeviceZone != deviceZone) &&
          computed.compareTo(lower) < 0) {
        _checkSameOriginCut(
          segment,
          replacement,
          computed,
          lower,
          boundaryBudget,
        );
      }
      final end = segment.upperSlot;
      final upper = end != null && end.compareTo(computed) < 0 ? end : computed;
      final beginning =
          segment.lowerSlot ?? _anchorSlot(segment.definition.rule);
      if (upper.compareTo(beginning) > 0) {
        prefixes[segment.definition.revision] = upper;
        // One original key cannot be historical in the old zone and also
        // newly generated in the replacement zone. Old history wins.
        if (segment.originRevision == replacement.originRevision &&
            upper.compareTo(lower) > 0) {
          lower = upper;
        }
      }
    }
    return (prefixes: prefixes, lower: lower, deviceZone: historicalDeviceZone);
  }

  /// Rejects a time change that would drop a still-valid future slot by
  /// shifting it into the past. This check is independent of cached rows.
  void _checkSameOriginCut(
    ScheduleSegment old,
    ScheduleSegment replacement,
    String oldFence,
    String newFence,
    _EditBoundaryBudget boundaryBudget,
  ) {
    final rule = replacement.definition.rule;
    final calendar = rule.calendar;
    final from = _date(oldFence.split('/').first)
        .dayNumber(calendar, clamp: true);
    final until =
        _date(newFence.split('/').first).dayNumber(calendar, clamp: true) + 1;
    RecurrenceCursor? cursor;
    do {
      final page = RecurrenceEngine.generate(
        rule: rule,
        originRevision: replacement.originRevision,
        fromDay: from,
        untilDay: until,
        budget: boundaryBudget.pageSize,
        after: cursor,
      );
      boundaryBudget.spend(page);
      cursor = page.next;
      final candidates = page.slots.where(
        (slot) =>
            old.contains(slot) &&
            slot.coordinate.compareTo(oldFence) >= 0 &&
            slot.coordinate.compareTo(newFence) < 0,
      );
      if (RecurrenceEngine.ranks(old.definition.rule, candidates).isNotEmpty) {
        throw ScheduleEditFailure(
          ScheduleEditError.protected,
          'The proposed timing would move an eligible nominal slot into the past.',
        );
      }
    } while (cursor != null);
  }

  /// Validates the first actual replacement candidate (not an anchor excluded
  /// by selectors). This is a preflight, not a promise that every future DST
  /// transition is projectable; every window still validates its own slots.
  void _validateReplacement(
    RecurrenceRule rule,
    int origin,
    OriginalScheduleSlot? sameSequenceCut,
    String? zone,
  ) {
    if (sameSequenceCut != null &&
        RecurrenceEngine.ranks(rule, [
          sameSequenceCut,
        ]).containsKey(sameSequenceCut)) {
      _resolveEdit(sameSequenceCut, rule, zone);
      return;
    }
    if (sameSequenceCut != null) return; // A shortened suffix can be empty.
    final first = RecurrenceEngine.generate(
      rule: rule,
      originRevision: origin,
      fromDay: rule.anchor.dayNumber(rule.calendar),
      untilDay: rule.calendar.lastDayNumber + 1,
    );
    if (first.slots.isNotEmpty) _resolveEdit(first.slots.first, rule, zone);
  }

  /// Checks original coordinates, recurrence, temporal context and affected
  /// history before writing. Preview runs the same planner as confirmation.
  /// [replacingDefaults] defers default validation to the combined write;
  /// protections for exact occurrence overrides always apply in this plan.
  Future<_SeriesEditPlan> _planSeriesEdit(
    String owner,
    ScheduleDefinition current,
    RecurrenceRule rule,
    String? occurrenceId,
    OccurrenceEditState? observedCut,
    int? civilToday,
    bool reconcile,
    String? historicalDeviceZone, {
    bool replacingDefaults = false,
  }) async {
    _validateEditDay(civilToday);
    if (!replacingDefaults) {
      await ReminderSettingsSql(_sql)
          .checkDefaults(owner, current.id, rule.time.shape);
    }
    if (historicalDeviceZone != null &&
        (!isNamedScheduleZone(historicalDeviceZone) ||
            _timezones.lookup(historicalDeviceZone) == null)) {
      throw ScheduleTimezoneException(
        historicalDeviceZone,
        'Unknown historical device timezone.',
      );
    }
    final segments = await _editSegments(owner, current.id);
    final rows = await _seriesRows(owner, current.id);
    final cutRow = occurrenceId == null ? null : rows[occurrenceId];
    if (occurrenceId != null && cutRow == null) {
      throw ScheduleEditFailure(
        ScheduleEditError.notFound,
        'The split occurrence is not active in this schedule.',
      );
    }
    final cutState = cutRow == null ? null : _editState(current, cutRow);
    if (observedCut != null) _expectObserved(observedCut, cutState!);
    final cut = cutState?.occurrence.original;
    final pivotIndex = cut == null
        ? segments.lastIndexWhere((segment) => !segment.historical)
        : segments.indexWhere((segment) => segment.contains(cut));
    if (pivotIndex < 0) {
      throw ScheduleEditFailure(
        ScheduleEditError.ambiguous,
        'The split is no longer in the effective timeline.',
        occurrenceId: occurrenceId,
      );
    }
    final pivot = segments[pivotIndex];
    if (pivot.historical) {
      throw ScheduleEditFailure(
        ScheduleEditError.protected,
        'The split belongs to a frozen historical prefix.',
        occurrenceId: occurrenceId,
      );
    }
    final keepsPrefix = cut != null && cut.coordinate != pivot.lowerSlot;
    if (pivotIndex + (keepsPrefix ? 2 : 1) > _scheduleSegmentLimit) {
      throw ScheduleEditFailure(
        ScheduleEditError.budget,
        'The edit would exceed the active segment budget.',
      );
    }
    final sameSequence = pivot.definition.rule.hasSameSequence(rule);
    if (!sameSequence && cut != null) {
      final cutDay = cut.date.dayNumber(cut.calendar, clamp: true);
      final newDay = rule.anchor.dayNumber(rule.calendar);
      if (newDay < cutDay ||
          (newDay == cutDay &&
              (rule.time.minuteOfDay ?? -1) < (cut.minuteOfDay ?? -1))) {
        throw ArgumentError(
          'The replacement anchor precedes the original split slot.',
        );
      }
    }
    if (cut != null &&
        !RecurrenceEngine.ranks(pivot.definition.rule, [
          cut,
        ]).containsKey(cut)) {
      throw ScheduleEditFailure(
        ScheduleEditError.ambiguous,
        'The effective rule does not admit the split slot.',
        occurrenceId: occurrenceId,
      );
    }

    final revision = current.revision + 1;
    final origin = sameSequence ? pivot.originRevision : revision;
    final next = ScheduleDefinition(
      id: current.id,
      ownerId: owner,
      target: current.target,
      revision: revision,
      rule: rule,
    );
    final oldSuffix = cut == null
        ? const <ScheduleSegment>[]
        : _editedNominalSegments(segments, pivotIndex, cut, null).toList();
    // Sample before asynchronous zone discovery. The transaction verifies
    // that the elapsed/future partition still holds when acquiring the edit.
    final sample = access.clock();
    var time = _editTime(
      civilToday,
      sample: sample,
      floating:
          rule.time.shape == ScheduleShape.date ||
          (civilToday != null &&
              segments.any(
                (segment) =>
                    segment.historical &&
                    segment.definition.rule.time.shape == ScheduleShape.date,
              )) ||
          (cut == null ? segments : oldSuffix).any(
            (segment) =>
                !segment.historical &&
                segment.definition.rule.time.shape == ScheduleShape.date,
          ),
    );
    final now = time.instant;
    final deviceRules = [
      // Matching occurrence overrides must retain a live placement even on
      // a direct edit that otherwise defers matching projection refreshes.
      if (reconcile ||
          _needsCutZone(rule, now) ||
          rows.values.any(
            (row) =>
                row.readNullable<String>('reminder_configuration') != null &&
                !_isProtected(row) &&
                row.readNullable<String>('exception_kind') == null,
          ))
        rule.time,
      for (final segment in oldSuffix)
        if (_mayHaveDeviceHistory(segment, now)) segment.definition.rule.time,
    ];
    final deviceTime = deviceRules
        .where((time) => time.zoneMode == ScheduleZoneMode.device)
        .firstOrNull;
    final zone = await _zoneFor(deviceTime);
    final replacement = ScheduleSegment(
      definition: next,
      originRevision: origin,
    );
    final wholeCut = cut == null
        ? _planWholeCut(
            segments,
            replacement,
            now,
            time.civilDay,
            zone,
            historicalDeviceZone,
          )
        : null;
    if (wholeCut != null &&
        segments.where((segment) => segment.historical).length +
                wholeCut.prefixes.length +
                1 >
            _scheduleSegmentLimit) {
      throw ScheduleEditFailure(
        ScheduleEditError.budget,
        'The edit would exceed the active segment budget.',
      );
    }
    final nominalScopes = <_EditNominalScope>[
      for (final segment
          in cut == null
              ? _editedNominalSegments(segments, pivotIndex, null, wholeCut)
              : oldSuffix)
        (segment: segment, zone: cut == null ? historicalDeviceZone : zone),
      (
        segment: ScheduleSegment(
          definition: next,
          originRevision: origin,
          lowerSlot: wholeCut?.lower ?? (sameSequence ? cut?.coordinate : null),
        ),
        zone: zone,
      ),
    ];
    // A changed origin cannot inherit a lexical fence from another
    // calendar, shape or zone. Check actual admissions after the proposed
    // lower fence is known, without silently clamping or reanchoring it.
    final boundaryBudget = _EditBoundaryBudget();
    final proposed = nominalScopes.last;
    for (final segment in segments) {
      if (segment.historical && segment.originRevision != origin) {
        _checkFrozenOverlap(
          segment,
          proposed.segment,
          now,
          time.civilDay,
          zone,
          boundaryBudget,
        );
      }
    }
    if (cut != null) {
      // Protect the entire edited suffix, not only the cached cut row.
      if (nominalScopes.any(
        (scope) =>
            _hasNominalStart(scope, null, now, boundaryBudget) ||
            (scope.segment.definition.rule.time.shape == ScheduleShape.date &&
                _hasSlotBeforeDay(
                  scope.segment,
                  time.civilDay!,
                  boundaryBudget,
                )),
      )) {
        throw ScheduleEditFailure(
          ScheduleEditError.protected,
          'The original or replacement suffix includes an occurrence that has started.',
          occurrenceId: occurrenceId,
        );
      }
    }
    final affected = _affectedSlots(
      rows.values,
      segments,
      cut == null ? 0 : pivotIndex,
      cut,
      wholeCut,
    );
    // A skip on a frozen base or a row outside a split is not being
    // temporally classified. Only require a mixed-shape civil context for
    // a placement whose editability actually depends on that day.
    if (time.civilDay == null &&
        affected.any(
          (entry) =>
              !_isProtected(entry.row) &&
              entry.item.placement.shape == ScheduleShape.date,
        )) {
      time = _editTime(civilToday, floating: true, sample: sample);
    }
    final ranks = sameSequence
        ? RecurrenceEngine.ranks(
            rule,
            affected
                .where((entry) => !entry.frozenPrefix)
                .map((entry) => entry.item.original!)
                .where((slot) => slot.originRevision == pivot.originRevision),
          )
        : const <OriginalScheduleSlot, int>{};
    if (reconcile) {
      _validateReplacement(rule, origin, sameSequence ? cut : null, zone);
    }
    // Carry a provable old-store witness forward before advancing its
    // revision pointer, even for an unrelated suffix. This copies existing
    // protection; it never classifies an out-of-scope slot by today's clock.
    final retained = {
      for (final entry in rows.entries)
        if (entry.value.read<int>('witnessed_move') != 0) entry.key,
    };
    final retiring = <String>{};
    // Null placement means advance only the revision: temporal intent and the
    // stored projection were already equivalent.
    final updating = <String, SchedulePlacement?>{};
    for (final entry in affected) {
      final item = entry.item;
      // Capture exactly what this revision knows, before disregarding a
      // frozen nominal prefix. Retention and the cut commit or roll back
      // together. A future move is neither retained nor reprojected.
      final protected = _protectedAtDecision(entry.row, item, time);
      if (protected) retained.add(item.id);
      if (entry.frozenPrefix) continue;
      final lower = wholeCut?.lower;
      final matched =
          ranks.containsKey(item.original) &&
          (lower == null || item.original!.coordinate.compareTo(lower) >= 0);
      final hasException =
          entry.row.readNullable<String>('exception_kind') != null;
      final reminder = entry.row.readNullable<String>('reminder_configuration');
      // An exact reminder override has the same correspondence requirement as
      // a schedule exception. A matched override does not freeze placement.
      if (!matched && (protected || hasException || reminder != null)) {
        throw ScheduleEditFailure(
          ScheduleEditError.ambiguous,
          'Cannot preserve occurrence ${item.id} across this edit. Choose a later split.',
          occurrenceId: item.id,
        );
      }
      if (protected || hasException) continue;
      ReminderSettingsSql.checkShape(
        ReminderSettingsSql.decode(reminder),
        rule.time.shape,
        occurrence: item.id,
      );
      if (!matched) {
        retiring.add(item.id);
      } else if (entry.segment.definition.rule.time == rule.time &&
          (rule.time.zoneMode != ScheduleZoneMode.device ||
              zone == null ||
              item.placement.resolvedTimezone == zone)) {
        updating[item.id] = null;
      } else if (reconcile || reminder != null) {
        final placement = _resolveEdit(item.original!, rule, zone);
        _checkEditDestination(placement, time, item.id);
        updating[item.id] = placement;
      } else {
        retiring.add(item.id);
      }
    }
    await _verifyEditZone(deviceTime, zone);

    return (
      next: next,
      rows: rows,
      segments: segments,
      pivotIndex: pivotIndex,
      cut: cut,
      origin: origin,
      wholeCut: wholeCut,
      affected: affected,
      retained: retained,
      retiring: retiring,
      updating: updating,
      time: time,
      nominalScopes: nominalScopes,
      liveZone: zone,
    );
  }

  /// Plans outside SQLite, then rechecks the observed state and publishes
  /// the revision, segment cut and projection changes in one transaction.
  /// Only the confirmed workflow resolves matching pending projections now.
  /// [wholePreview] additionally binds the entire plan and captured context;
  /// direct commands and suffix tokens retain their original semantics.
  /// [writeReminders] validates explicitly edited defaults against the final
  /// segments and placements. A failure rolls back the entire revision.
  EResultFuture<ScheduleDefinition> _applySeriesEdit(
    ScheduleDefinition observed,
    RecurrenceRule rule,
    String? occurrenceId,
    OccurrenceEditState? observedCut,
    String? confirmationToken,
    int? civilToday,
    bool reconcile,
    String? historicalDeviceZone, {
    ScheduleWholePreview? wholePreview,
    Future<void> Function(ScheduleDefinition)? writeReminders,
  }) => _editAttempt(() async {
    final owner = access.owner;
    final current = await _checked(owner, observed, current: true);
    await access.validateScheduleExecution(current.id);
    // The confirmed whole-series path is separate from the existing direct
    // and suffix APIs. An explicit civil context cannot replace its preview.
    if (wholePreview != null &&
        (current != wholePreview.schedule ||
            civilToday != wholePreview.civilToday)) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'The observed schedule or civil edit date changed. Preview the edit again.',
      );
    }
    final _SeriesEditPlan plan;
    try {
      plan = await _planSeriesEdit(
        owner,
        current,
        rule,
        occurrenceId,
        observedCut,
        civilToday,
        reconcile,
        historicalDeviceZone,
        replacingDefaults: writeReminders != null,
      );
    } on ScheduleEditFailure catch (failure) {
      if ((confirmationToken == null && wholePreview == null) ||
          failure.reason != ScheduleEditError.protected) {
        rethrow;
      }
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'The preview is no longer temporally eligible. Preview the edit again.',
        occurrenceId: occurrenceId,
      );
    }
    if (confirmationToken != null && confirmationToken != _splitToken(plan)) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'The proposed suffix changed. Preview the edit again.',
        occurrenceId: occurrenceId,
      );
    }
    if (wholePreview != null) _expectWholePreview(wholePreview, plan);
    final revision = plan.next.revision;
    return _sql.transaction(() async {
      _expectEditOwner(owner);
      await _checked(owner, current, current: true);
      await access.validateScheduleExecution(current.id);
      if (writeReminders == null) {
        await ReminderSettingsSql(_sql)
            .checkDefaults(owner, current.id, rule.time.shape);
      }
      if (!_sameOccurrenceSnapshot(
        await _seriesRows(owner, current.id),
        plan.rows,
      )) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'Occurrences changed while planning the edit. Reload before editing.',
        );
      }
      _expectEditOwner(owner);
      // This synchronous sample is the temporal linearization point. The
      // nominal guard also works with no stored rows. Cached placements
      // still need their own check: moves and recorded zones can differ
      // from the nominal rule. No awaited operation precedes the first write.
      final commitTime = _writeTime(plan.time);
      _checkSeriesDecision(plan, commitTime);
      final updated = await _sql.write(
        'UPDATE schedules SET current_revision=? WHERE id=? AND owner_id=? AND current_revision=?',
        [revision, current.id, owner, current.revision],
        {'schedules'},
      );
      if (updated != 1) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'Schedule changed. Reload before editing.',
        );
      }
      await _insertRevision(plan.next, decidedAt: commitTime.instant);
      await _writeSeriesCut(
        plan.next,
        plan.segments,
        plan.pivotIndex,
        original: plan.cut,
        origin: plan.origin,
        wholeCut: plan.wholeCut,
      );
      await _writeSeriesPlacements(
        owner,
        revision,
        plan.retained,
        plan.retiring,
        plan.updating,
      );
      await writeReminders?.call(plan.next);
      _expectEditOwner(owner);
      return plan.next;
    });
  });

  /// Closes the old suffix and adds one replacement segment. Earlier prefixes
  /// and all inactive lineage remain intact. Bounds are half-open in the original sequence.
  Future<void> _writeSeriesCut(
    ScheduleDefinition next,
    List<ScheduleSegment> segments,
    int pivotIndex, {
    required OriginalScheduleSlot? original,
    required int origin,
    required _WholeSeriesCut? wholeCut,
  }) async {
    final pivot = segments[pivotIndex];
    for (final segment in segments.skip(wholeCut == null ? pivotIndex : 0)) {
      if (segment.historical) continue;
      final revision = segment.definition.revision;
      final historicalUpper = wholeCut?.prefixes[revision];
      if (historicalUpper != null) {
        await _sql.write(
          '''UPDATE schedule_segments SET upper_slot=?,historical=1,historical_device_zone=?
            WHERE schedule_id=? AND revision=? AND owner_id=?''',
          [
            historicalUpper,
            segment.definition.rule.time.zoneMode == ScheduleZoneMode.device
                ? wholeCut!.deviceZone
                : null,
            next.id,
            revision,
            next.ownerId,
          ],
          {'schedule_segments'},
        );
      } else if (revision == pivot.definition.revision &&
          original != null &&
          original.coordinate != pivot.lowerSlot) {
        await _sql.write(
          'UPDATE schedule_segments SET upper_slot=? WHERE schedule_id=? AND revision=? AND owner_id=?',
          [original.coordinate, next.id, revision, next.ownerId],
          {'schedule_segments'},
        );
      } else {
        await _sql.write(
          'UPDATE schedule_segments SET active=0 WHERE schedule_id=? AND revision=? AND owner_id=?',
          [next.id, revision, next.ownerId],
          {'schedule_segments'},
        );
      }
    }
    await _insertSegment(
      ScheduleSegment(
        definition: next,
        originRevision: origin,
        replacesRevision: pivot.definition.revision,
        lowerSlot:
            wholeCut?.lower ??
            (origin == pivot.originRevision
                ? (original?.coordinate ?? pivot.lowerSlot)
                : null),
      ),
    );
  }

  /// Writes only visibility, provenance and approved placements, never keys,
  /// completion state, activity or goal references. The caller owns rollback.
  Future<void> _writeSeriesPlacements(
    String owner,
    int revision,
    Set<String> retained,
    Set<String> retiring,
    Map<String, SchedulePlacement?> updating,
  ) => _sql.database.batch((batch) {
    const changed = [
      TableUpdate('scheduled_occurrences', kind: UpdateKind.update),
    ];
    for (final id in retained) {
      batch.customStatement(
        'UPDATE scheduled_occurrences SET retained=1 WHERE id=? AND owner_id=?',
        [id, owner],
        changed,
      );
    }
    for (final id in retiring) {
      batch.customStatement(
        'UPDATE scheduled_occurrences SET retired=1 WHERE id=? AND owner_id=?',
        [id, owner],
        changed,
      );
    }
    for (final entry in updating.entries) {
      final placement = entry.value;
      if (placement == null) {
        batch.customStatement(
          'UPDATE scheduled_occurrences SET schedule_revision=? WHERE id=? AND owner_id=?',
          [revision, entry.key, owner],
          changed,
        );
      } else {
        batch.customStatement(
          '''UPDATE scheduled_occurrences SET schedule_revision=?, shape=?, civil_day=?,
            start_ms=?, end_ms=?, resolved_timezone=? WHERE id=? AND owner_id=?''',
          [revision, ..._placement(placement), entry.key, owner],
          changed,
        );
      }
    }
  });
}
