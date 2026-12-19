part of 'drift_schedule_repository.dart';

/// One admitted original `slot` and the effective segment's immutable
/// `segment`. Its definition and frozen context determine placement, not the key.
typedef _NominalSource = ({OriginalScheduleSlot slot, ScheduleSegment segment});

/// Projection input selected from either the original series or a move's
/// replacement intent. The `slot` and `rule` are resolver inputs; `revision`
/// is the revision to persist. A move uses `previous` for its durable identity,
/// not the destination coordinates. A `retired` row can reactivate only by
/// original key.
typedef _ProjectionSource = ({
  OriginalScheduleSlot slot,
  RecurrenceRule rule,
  int revision,
  ScheduleOccurrence? previous,
  bool retired,
  String? frozenZone,
});

/// A precomputed projection and its existing row, if any. Replacement intent
/// never changes the original identity or the source revision of a moved row.
/// `retired` distinguishes reactivation from an update to a visible row;
/// `refresh` identifies an existing timed placement subject to the
/// commit-time check against moving into the past, including data updates.
typedef _Projection = ({
  ScheduleOccurrence item,
  ScheduleOccurrence? previous,
  bool retired,
  bool refresh,
});

/// Plans one owned window, then validates and publishes all pages together.
/// Candidate evaluation and batch size are bounded independently of series
/// length. Safe to retry after a failure, restart, or stale optimistic read.
final class _OccurrenceMaterialization {
  /// Uses [repository] to capture the selected profile before the first await.
  /// [schedule] supplies the observed revision and [window] bounds the result.
  _OccurrenceMaterialization(this.repository, this.schedule, this.window)
    : owner = repository.access.owner;

  /// Shared Drift mapping, SQL connection and injected services.
  final DriftScheduleRepository repository;

  /// The caller's observed current revision and owned work target.
  final ScheduleDefinition schedule;

  /// Effective, not nominal, inclusion criteria.
  final MaterializationWindow window;

  /// Owner pinned across planning, platform awaits and commit retries.
  final String owner;

  /// Total examined candidates, including padded days and SKIP rank prefixes.
  static const _candidateLimit = 8192;

  /// Bound on effective/move query rows, mutations and returned occurrences.
  /// Additional stored nominal matches are bounded by [_candidateLimit].
  static const _rowLimit = 4096;

  /// Indexed key lookups stay below SQLite's conservative bind limit.
  static const _keyChunk = 400;

  /// Small retry bound for competing writes or a device-zone change in flight.
  static const _attempts = 3;

  /// Conservative envelope for signed IANA/TZif offsets, including historic
  /// dateline shifts. The resolver can shift a gap forward, but the resulting
  /// instant still equals wall time minus one of the recorded offsets.
  static const _offsetLimit = maximumScheduleOffsetMillis;

  /// Unix civil-day scale, used as an arithmetic axis, not a local midnight.
  static const _day = Duration.millisecondsPerDay;

  /// Configured clock, storage and data adapters are owned by the repository.
  SqlStore get _sql => repository._sql;

  /// Converts a wall scalar to an ordinal, flooring negative epoch values.
  static int _dayOf(int value) => (value - value % _day) ~/ _day;

  /// Broad timed source-day envelope. [precedingDays] includes any nominal
  /// range carry before the query, in addition to the signed offset envelope.
  /// A translated long range can end two civil days after its start. Once-only
  /// move destinations still require at most the default one-day lookback.
  ({int from, int until}) _timedDays({int precedingDays = 1}) => (
    from:
        _dayOf(window.from.millisecondsSinceEpoch - _offsetLimit) -
        precedingDays,
    until: _dayOf(window.until.millisecondsSinceEpoch - 1 + _offsetLimit) + 1,
  );

  /// Returns the visible occurrences after commit. Stale input, unavailable
  /// zones or rules, exceeded budgets, and persistence failures abort the
  /// request; an exhausted optimistic retry does not return a partial result.
  Future<List<ScheduleOccurrence>> run() async {
    // A work lifecycle action retires the rule for future execution. Keep
    // stored history visible and never project another slot from this rule.
    if (await _retiredForLifecycle()) return _retainedLifecycleRows();
    final segments = await _segments();
    final nominal = _nominal(segments);
    for (var attempt = 0; attempt < _attempts; attempt++) {
      final before = await _snapshot(nominal.keys);
      final work = _plan(nominal, before, repository.access.now)
          .where(
            (candidate) =>
                _wasVisible(candidate) ||
                _couldIntersect(
                  candidate.slot,
                  candidate.rule,
                  candidate.frozenZone,
                ),
          )
          .toList();
      final device = work.any(
        (source) =>
            source.rule.time.zoneMode == ScheduleZoneMode.device &&
            source.frozenZone == null,
      );
      final zone = device ? await _captureZone() : null;
      final projections = _project(work, zone);

      // Capture occurs outside SQLite. If travel or a settings change was
      // observed during planning, discard the whole plan before any write.
      if (device && zone != await _captureZone()) continue;
      // Only revalidation, publication and the result read share the SQLite
      // transaction. No zone calls or recurrence expansion can hold it open.
      final committed = await _sql.transaction(() async {
        await _checkSchedule();
        if (await _retiredForLifecycle()) return _retainedLifecycleRows();
        final current = await _snapshot(nominal.keys);
        // The current revision guards immutable segment boundaries. Re-reading
        // rows guards exception versions, linked activity, completion and
        // competing inserts. Replan instead of replaying stale side effects.
        if (!_sameOccurrenceSnapshot(current, before)) return null;
        // A failure in the batch or final read rolls back all pages. Drift
        // publishes the table updates only when this transaction commits.
        await _publish(projections);
        final visible = await _visibleRows();
        _checkRowLimit(visible.length);
        _checkOwner();
        return List<ScheduleOccurrence>.unmodifiable(
          visible.map(repository._occurrence),
        );
      });
      if (committed != null) return committed;
    }
    throw StateError(
      'Schedule placements or the device timezone changed. Retry the window.',
    );
  }

  /// Checks within the publication transaction as well as before expansion.
  Future<bool> _retiredForLifecycle() async =>
      await _sql
          .select(
            '''
        SELECT s.id FROM schedules s WHERE s.owner_id=? AND s.id=?
        AND (NOT (${WorkRecordAccess.executableTarget('s')}) OR EXISTS(
          SELECT 1 FROM schedule_lifecycle_cutoffs cut WHERE cut.schedule_id=s.id))
        ''',
            [owner, schedule.id],
          )
          .getSingleOrNull() !=
      null;

  /// Reads retained placement facts without expanding a retired rule.
  Future<List<ScheduleOccurrence>> _retainedLifecycleRows() async {
    await repository._checked(owner, schedule, current: true);
    final rows = await _visibleRows();
    _checkRowLimit(rows.length);
    _checkOwner();
    return List.unmodifiable(rows.map(repository._occurrence));
  }

  /// Refuses to publish into a profile that ceased being the active owner.
  void _checkOwner() {
    if (repository.access.owner != owner) {
      throw StateError('The local profile changed. Retry the window.');
    }
  }

  /// Checks the revision token and rejects any opaque slot in this series:
  /// an out-of-window legacy row can still have an ambiguous original key.
  Future<void> _checkSchedule() async {
    _checkOwner();
    await repository._checked(owner, schedule, current: true);
    final opaque = await _sql.select(
      'SELECT id FROM scheduled_occurrences WHERE owner_id=? AND schedule_id=? AND original_slot IS NULL LIMIT 1',
      [owner, schedule.id],
    ).getSingleOrNull();
    if (opaque != null) {
      throw StateError('Legacy occurrence requires reconciliation.');
    }
  }

  /// Reads bounded effective segments. A missing timeline is never inferred
  /// from the latest revision or a legacy UTC placement.
  Future<List<ScheduleSegment>> _segments() async {
    await _checkSchedule();
    final segments = await repository._segments(
      owner,
      schedule.id,
      limit: _scheduleSegmentLimit + 1,
    );
    if (segments.isEmpty) {
      throw StateError('Legacy schedule requires reconciliation.');
    }
    if (segments.length > _scheduleSegmentLimit) {
      throw StateError('Schedule exceeds the materialization segment budget.');
    }
    return segments;
  }

  /// Follows engine cursors, including empty pages with counted SKIP prefixes.
  /// Cuts are compared in the original sequence; clamped or moved dates never
  /// choose a revision. Range carry widens only the timed segment's scan bound.
  /// The total request budget still prevents unbounded cursors.
  Map<String, _NominalSource> _nominal(List<ScheduleSegment> segments) {
    const axis = ScheduleCalendar.gregorian;
    var examined = 0;
    final nominal = <String, _NominalSource>{};
    for (final segment in segments) {
      final definition = segment.definition;
      final rule = definition.rule;
      final floating = rule.time.shape == ScheduleShape.date;
      final bounds = floating
          ? (from: window.civilFrom, until: window.civilUntil)
          : _timedDays(
              precedingDays: rule.maximumRangeEndDayOffset > 1 ? 2 : 1,
            );
      // Use cut days to avoid scanning superseded dates. The exact coordinate
      // comparison below distinguishes different minutes on a cut day.
      final lower = segment.lowerSlot;
      final upper = segment.upperSlot;
      final firstDay = lower == null
          ? axis.firstDayNumber
          : _cutDay(lower, rule.calendar);
      final lastDay = upper == null
          ? axis.lastDayNumber
          : _cutDay(upper, rule.calendar);
      final from = bounds.from.clamp(firstDay, axis.lastDayNumber + 1);
      final until = bounds.until.clamp(axis.firstDayNumber, lastDay + 1);
      if (from >= until) continue;

      RecurrenceCursor? cursor;
      do {
        final remaining = _candidateLimit - examined;
        if (remaining == 0) {
          throw StateError(
            'Materialization candidate budget exceeded. Narrow the window.',
          );
        }
        final page = RecurrenceEngine.generate(
          rule: rule,
          originRevision: segment.originRevision,
          fromDay: from,
          untilDay: until,
          budget: remaining.clamp(1, RecurrenceEngine.maxBudget),
          after: cursor,
        );
        // Count examined candidates rather than emitted slots: an empty SKIP
        // prefix page still consumes work and must advance the cursor.
        examined += page.examined;
        cursor = page.next;
        for (final slot in page.slots.where(segment.contains)) {
          if (nominal.containsKey(slot.key)) {
            throw StateError(
              'Two effective segments claim the same original slot.',
            );
          }
          nominal[slot.key] = (slot: slot, segment: segment);
        }
      } while (cursor != null);
    }
    return nominal;
  }

  /// Clips scanning at a stored original coordinate while retaining its full cut.
  int _cutDay(String coordinate, ScheduleCalendar calendar) => repository
      ._date(coordinate.split('/').first)
      .dayNumber(calendar, clamp: true);

  /// Scope shared by all materialization reads; IDs alone are not authorization.
  static const _where =
      '${DriftScheduleRepository._occurrences} WHERE o.owner_id=? AND o.schedule_id=?';

  /// Values for the common effective-window SQL predicate.
  List<int> get _windowArgs => [
    window.civilFrom,
    window.civilUntil,
    window.until.millisecondsSinceEpoch,
    window.from.millisecondsSinceEpoch,
    window.from.millisecondsSinceEpoch,
  ];

  /// Reads committed-style effective membership from within the transaction.
  /// This includes moved-in and retained placements with no nominal match.
  Future<List<QueryRow>> _visibleRows() => _sql
      .select(
        '''$_where AND o.retired=0 AND e.kind IS NOT 'skip'
      AND (${DriftScheduleRepository._effectiveWindow})
      AND (o.status='completed' OR activity OR (${WorkRecordAccess.visibleScheduleHistory('o')}))
      ORDER BY o.start_ms,o.civil_day,o.id LIMIT ?''',
        [owner, schedule.id, ..._windowArgs, _rowLimit + 1],
      )
      .get();

  /// Reads candidate rows by durable key, current effective matches, and
  /// following-device moves that could enter from an old out-of-window
  /// placement. A skip/move's FK guarantees it already has a projection row.
  Future<Map<String, QueryRow>> _snapshot(Iterable<String> keys) async {
    final bounds = _timedDays();
    final destinations = <String>[];
    final dates = <Object>[];
    for (final calendar in ScheduleCalendar.values) {
      final first = bounds.from.clamp(
        calendar.firstDayNumber,
        calendar.lastDayNumber + 1,
      );
      final last = (bounds.until - 1).clamp(
        calendar.firstDayNumber - 1,
        calendar.lastDayNumber,
      );
      if (first > last) continue;
      destinations.add(
        '(e.replacement_calendar=? AND e.replacement_date BETWEEN ? AND ?)',
      );
      dates.addAll([
        calendar.name,
        calendar.dateFromDayNumber(first).coordinate,
        calendar.dateFromDayNumber(last).coordinate,
      ]);
    }
    final relevant = await _sql
        .select(
          '''$_where AND o.retired=0 AND (
        (e.kind IS NOT 'skip' AND (${DriftScheduleRepository._effectiveWindow}))
        ${destinations.isEmpty ? '' : "OR (e.kind='move' AND e.timezone_mode='device' AND (${destinations.join(' OR ')}))"}
      ) LIMIT ?''',
          [owner, schedule.id, ..._windowArgs, ...dates, _rowLimit + 1],
        )
        .get();
    final rows = {
      for (final row in relevant) row.read<String>('nominal_key'): row,
    };
    // The extra row is a sentinel, never a successful truncated result.
    _checkRowLimit(rows.length);
    final outstanding = keys.where((key) => !rows.containsKey(key)).toList();
    for (var start = 0; start < outstanding.length; start += _keyChunk) {
      final chunk = outstanding.skip(start).take(_keyChunk).toList();
      final binds = List.filled(chunk.length, '?').join(',');
      final found = await _sql.select('$_where AND o.nominal_key IN ($binds)', [
        owner,
        schedule.id,
        ...chunk,
      ]).get();
      for (final row in found) {
        rows[row.read<String>('nominal_key')] = row;
      }
    }
    return rows;
  }

  /// Fails before reporting a truncated result or publishing oversized work.
  void _checkRowLimit(int count) {
    if (count > _rowLimit) {
      throw StateError(
        'Materialization row budget exceeded. Narrow the window.',
      );
    }
  }

  /// Selects editable candidates from [nominal] and persisted [rows], using
  /// [now] in epoch milliseconds to protect started placements. No zone is
  /// resolved for a skip, protected history, or an authoritative fixed move.
  List<_ProjectionSource> _plan(
    Map<String, _NominalSource> nominal,
    Map<String, QueryRow> rows,
    int now,
  ) {
    final work = <_ProjectionSource>[];
    for (final key in {...nominal.keys, ...rows.keys}) {
      final row = rows[key];
      final source = nominal[key];
      if (row != null && repository._isProtected(row)) continue;
      final previous = row == null ? null : repository._occurrence(row);
      final retired = row?.read<int>('retired') == 1;
      // A started range is historical too: refresh cannot move its beginning.
      if (!retired && _timedStartReached(previous?.placement, now)) continue;
      final kind = row?.readNullable<String>('exception_kind');
      if (kind == 'skip') continue;
      if (kind == 'move') {
        if (row!.readNullable<String>('timezone_mode') != 'device') continue;
        final rule = RecurrenceRule.once(
          calendar: ScheduleCalendar.values.byName(
            row.read<String>('replacement_calendar'),
          ),
          anchor: repository._date(row.read<String>('replacement_date')),
          time: repository._time(row),
        );
        // The destination is only a temporal input. Its temporary slot is
        // never persisted or used as an identity.
        work.add((
          slot: OriginalScheduleSlot(
            originRevision: previous!.original!.originRevision,
            calendar: rule.calendar,
            date: rule.anchor,
            minuteOfDay: rule.time.minuteOfDay,
          ),
          rule: rule,
          revision: previous.scheduleRevision,
          previous: previous,
          retired: false,
          frozenZone: null,
        ));
      } else if (source != null) {
        if (previous != null && previous.original != source.slot) {
          throw StateError('Conflicting original occurrence slot.');
        }
        final segment = source.segment;
        // A stored historical placement is authoritative even when its
        // captured zone differs from the prefix used for uncached slots.
        if (segment.historical && previous != null && !retired) continue;
        work.add((
          slot: source.slot,
          rule: segment.definition.rule,
          revision: segment.definition.revision,
          previous: previous,
          retired: retired,
          frozenZone: segment.historicalDeviceZone,
        ));
      }
    }
    return work;
  }

  /// Reads and validates the exact OS-provided name, never an offset fallback.
  Future<String> _captureZone() async {
    final provider = repository._deviceZone;
    if (provider == null) {
      throw const ScheduleTimezoneException(
        null,
        'Device timezone discovery is unavailable.',
      );
    }
    final name = await provider.capture();
    if (!isNamedScheduleZone(name) ||
        repository._timezones.lookup(name) == null) {
      throw ScheduleTimezoneException(
        name,
        'Unknown or unsupported device timezone.',
      );
    }
    return name;
  }

  /// An old visible placement may need to leave this window on refresh, even
  /// when the new nominal or destination cannot land inside it.
  bool _wasVisible(_ProjectionSource source) =>
      !source.retired &&
      source.previous != null &&
      window.includes(source.previous!.placement);

  /// Resolves only potentially relevant placements; a gap-adjusted start and
  /// the end are still filtered using actual effective interval membership.
  List<_Projection> _project(List<_ProjectionSource> work, String? zone) {
    final projections = <_Projection>[];
    for (final candidate in work) {
      final previous = candidate.previous;
      final projectionZone = candidate.frozenZone ?? zone;
      final wasVisible = _wasVisible(candidate);
      final refresh =
          previous != null &&
          !candidate.retired &&
          candidate.rule.time.zoneMode != null;
      // An application update can change offsets without changing the zone
      // name or schedule revision. Resolve eligible candidates again; the
      // equality check below still keeps unchanged replay write-free.
      if (!wasVisible &&
          !_couldIntersect(candidate.slot, candidate.rule, projectionZone)) {
        continue;
      }
      final placement = repository._resolveEdit(
        candidate.slot,
        candidate.rule,
        projectionZone,
      );
      if (!wasVisible && !window.includes(placement)) continue;
      if (!candidate.retired &&
          previous?.placement == placement &&
          previous?.scheduleRevision == candidate.revision) {
        continue;
      }
      projections.add((
        item: ScheduleOccurrence(
          // Retain already persisted IDs, including legacy/random allocations.
          // For new rows, derive the ID solely from scoped original identity.
          id: previous?.id ?? _newOccurrenceId(candidate.slot),
          scheduleId: schedule.id,
          scheduleRevision: candidate.revision,
          original: previous?.original ?? candidate.slot,
          placement: placement,
        ),
        previous: previous,
        retired: candidate.retired,
        refresh: refresh,
      ));
    }
    _checkRowLimit(projections.length);
    return projections;
  }

  /// New opaque IDs are independent of when a window first materializes.
  /// Length-prefix the owner and schedule to separate arbitrary user IDs.
  String _newOccurrenceId(OriginalScheduleSlot slot) => const Uuid().v5(
    Namespace.url.value,
    'zamaan:occurrence:v1:${owner.length}:$owner'
    '${schedule.id.length}:${schedule.id}${slot.key}',
  );

  /// Rejects padded candidates whose possible UTC endpoints cannot intersect.
  /// A gap uses one of the same offsets, so this check cannot discard a valid
  /// shifted placement. Use the same nominal end as the resolver, including
  /// translated range carries; coverage and elapsed positivity remain its job.
  bool _couldIntersect(
    OriginalScheduleSlot slot,
    RecurrenceRule rule,
    String? device,
  ) {
    final day = slot.date.dayNumber(
      slot.calendar,
      clamp: rule.invalidDatePolicy == InvalidDatePolicy.clamp,
    );
    final minute = slot.minuteOfDay;
    if (minute == null) {
      return day >= window.civilFrom && day < window.civilUntil;
    }
    final time = rule.time;
    final id = time.zoneMode == ScheduleZoneMode.fixed
        ? time.timezoneId
        : device;
    final rules = id == null ? null : repository._timezones.lookup(id);
    final min = rules?.minOffsetMillis ?? -_offsetLimit;
    final max = rules?.maxOffsetMillis ?? _offsetLimit;
    if (min < -_offsetLimit || max > _offsetLimit) {
      throw ScheduleTimezoneException(
        id,
        'Offset outside the supported IANA scheduling envelope.',
      );
    }
    const minuteMillis = Duration.millisecondsPerMinute;
    final start = day * _day + minute * minuteMillis;
    if (start - max >= window.until.millisecondsSinceEpoch) return false;
    final end = rule.nominalRangeEnd(minute);
    final from = window.from.millisecondsSinceEpoch;
    if (end == null) return start - min >= from;
    final endWall = (day + end.dayOffset) * _day + end.minute * minuteMillis;
    return endWall - min > from;
  }

  /// Publishes prevalidated changes via one bound Drift batch inside the caller's
  /// transaction. The unique schedule/key and original-slot constraints are the
  /// final duplicate guards. No replace/delete can break history references.
  Future<void> _publish(List<_Projection> projections) async {
    final now = repository.access.now;
    await _sql.database.batch((batch) {
      for (final projection in projections) {
        final item = projection.item;
        final previous = projection.previous;
        final placement = repository._placement(item.placement);
        if (previous == null) {
          batch.customStatement(
            '''INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,
                origin_revision,original_slot,shape,civil_day,start_ms,end_ms,resolved_timezone,status)
                VALUES (?,?,?,?,?,?,?,?,?,?,?,?,'planned')''',
            [
              item.id,
              owner,
              schedule.id,
              item.scheduleRevision,
              item.nominalKey,
              item.original!.originRevision,
              item.original!.coordinate,
              ...placement,
            ],
            const [
              TableUpdate('scheduled_occurrences', kind: UpdateKind.insert),
            ],
          );
        } else {
          // Recheck the clock at commit. Never move an already-started
          // placement or rebase a future slot into the past after travel or a
          // timezone-data update, including ordinary fixed-zone intent.
          if ((!projection.retired &&
                  _timedStartReached(previous.placement, now)) ||
              (projection.refresh && _timedStartReached(item.placement, now))) {
            continue;
          }
          // Update only placement/revision fields. IDs, original coordinates,
          // completion state, sessions and goal references are not rewritten.
          batch.customStatement(
            '''UPDATE scheduled_occurrences SET schedule_revision=?,shape=?,civil_day=?,
              start_ms=?,end_ms=?,resolved_timezone=?,retired=0 WHERE id=? AND owner_id=?''',
            [item.scheduleRevision, ...placement, item.id, owner],
            const [
              TableUpdate('scheduled_occurrences', kind: UpdateKind.update),
            ],
          );
        }
      }
    });
  }
}
