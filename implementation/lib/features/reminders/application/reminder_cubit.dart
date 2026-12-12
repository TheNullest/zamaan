import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../domain/reminder_plan.dart';
import 'reminder_contracts.dart';

/// Application-owned workflow that serializes operations on the one device.
/// SQLite is authoritative for intent; this Cubit reports reconciliation only.
final class ReminderCubit extends Cubit<ReminderReport> {
  /// Injects committed [store], device [gateway], [identity] and UTC [clock].
  ReminderCubit(this.store, this.gateway, this.identity, this.clock)
    : super(_pending);

  /// Store used for committed plans, fencing, and recoverable device effects.
  final ReminderReconciliationStore store;

  /// Permission discovery and per-device notification effects.
  final ReminderGateway gateway;

  /// Current local selection and its after-commit profile events.
  final CurrentUserProvider identity;

  /// Sampled for planning and again before each external installation.
  final DateTime Function() clock;

  /// Only the next 24 hours of future triggers are installed per successful pass.
  static const horizon = Duration(days: 1);

  /// Maximum owned platform requests concurrently installed by this workflow.
  static const capacity = reminderDeviceCapacity;

  /// Pending report emitted when a pass is scheduled.
  static const ReminderReport _pending = (
    state: ReminderDeliveryState.pending,
    exact: 0,
    approximate: 0,
    outside: 0,
    failures: 0,
  );

  /// Subscriptions belong to the Cubit and are canceled before disposing SQLite.
  final _subscriptions = <StreamSubscription<dynamic>>[];

  /// One drain promise prevents overlapping calls, including compensation.
  Future<void>? _draining;

  /// A committed input arrived while no pass or an earlier pass was running.
  bool _queued = false;

  /// An input requires fresh authoritative materialization.
  bool _refresh = false;

  /// Recovery replays even acknowledged requests because the OS can revoke them.
  bool _replay = false;

  /// Changes synchronously on profile transitions, including A → B → A.
  int _epoch = 0;

  /// Owner last observed from a committed profile event.
  String _owner = '';

  /// Prevents new queued work while disposal drains the in-flight call.
  bool _closing = false;

  /// Stops ordinary passes while recovery owns the installation.
  bool _suspended = false;

  /// Blocks new platform effects and drains an admitted pass and compensation.
  /// An outstanding permission interaction prevents acquiring maintenance.
  Future<void>? suspendForRecovery() {
    if (_closing || _prompting || _suspended) return null;
    _suspended = true;
    _epoch++;
    _queued = _refresh = _replay = false;
    return _draining ?? Future.value();
  }

  /// Restarts ordinary reconciliation if maintenance kept this generation.
  void resumeAfterRecovery() {
    if (_closing) return;
    _suspended = false;
    unawaited(refresh());
  }

  /// Ensures a repeated permission action cannot start another OS prompt.
  bool _prompting = false;

  /// Starts observing committed changes and performs the startup recovery pass.
  void start() {
    if (_subscriptions.isNotEmpty || _closing) return;
    _owner = identity.userId;
    _subscriptions.add(
      identity.userChanges.listen((profile) {
        final owner = profile?.id ?? '';
        if (_owner == owner) return;
        _owner = owner;
        _epoch++;
        unawaited(refresh());
      }),
    );
    _subscriptions.add(
      store.changes.listen(
        (inputs) {
          unawaited(_enqueue(materialize: inputs, replay: false));
        },
        onError: (Object _) {
          if (!_closing && !_suspended) {
            emit((
              state: ReminderDeliveryState.failed,
              exact: 0,
              approximate: 0,
              outside: 0,
              failures: 1,
            ));
          }
        },
      ),
    );
    unawaited(refresh());
  }

  /// Refreshes timezone authority and recovers possibly lost native requests.
  /// Call on startup/resume and after returning from notification settings.
  Future<void> refresh() => _enqueue(materialize: true, replay: true);

  /// Advances the scheduling horizon during foreground use without forcing a
  /// replay of unchanged, acknowledged platform requests.
  Future<void> replenish() => _enqueue(materialize: true, replay: false);

  /// Samples permission and scheduling capability without a prompt or write.
  Future<ReminderCapability> readCapability() => gateway.capability();

  /// Whether this adapter exposes an explicit OS settings action.
  bool get canOpenSettings => gateway is ReminderSettingsGateway;

  /// Contextual permission action for UI handlers. Errors become workflow
  /// state. A subsequent refresh checks the actual capability after return.
  /// [exact] selects the exact-alarm permission. [settings] selects ordinary
  /// notification settings when the installed adapter supports them.
  Future<void> requestPermission({
    bool exact = false,
    bool settings = false,
  }) async {
    if (_prompting || _closing || _suspended || identity.userId.isEmpty) return;
    final owner = identity.userId;
    final epoch = _epoch;
    _prompting = true;
    try {
      if (settings) {
        if (gateway case final ReminderSettingsGateway adapter) {
          await adapter.openNotificationSettings();
        }
      } else if (exact) {
        await gateway.requestExactAlarms();
      } else {
        await gateway.requestNotifications();
      }
      await refresh();
    } on Object {
      if (_current(owner, epoch)) {
        emit((
          state: ReminderDeliveryState.failed,
          exact: 0,
          approximate: 0,
          outside: 0,
          failures: 1,
        ));
      }
    } finally {
      _prompting = false;
    }
  }

  /// Coalesces commits and executes all platform calls on the same serial path.
  Future<void> _enqueue({required bool materialize, required bool replay}) {
    if (_closing || _suspended) return Future.value();
    _queued = true;
    _refresh |= materialize;
    _replay |= replay;
    return _draining ??= Future<void>.microtask(_drain);
  }

  /// Drains the latest state after each outstanding pass without reentrancy.
  Future<void> _drain() async {
    try {
      while (_queued && !_closing && !_suspended) {
        final materialize = _refresh;
        final replay = _replay;
        _queued = _refresh = _replay = false;
        final owner = identity.userId;
        final epoch = _epoch;
        emit(_pending);
        try {
          final result = await _reconcile(owner, epoch, materialize, replay);
          if (_current(owner, epoch) && !_queued) emit(result);
        } on Object {
          if (_current(owner, epoch) && !_queued) {
            emit((
              state: ReminderDeliveryState.failed,
              exact: 0,
              approximate: 0,
              outside: 0,
              failures: 1,
            ));
          }
        }
      }
    } finally {
      _draining = null;
    }
  }

  /// Validates both the owner and the captured selection lifetime.
  bool _current(String owner, int epoch) =>
      !_closing && !_suspended && _epoch == epoch && identity.userId == owner;

  /// Cancels old effects first, then installs earliest eligible requests. Every
  /// external call uses either a durable journal identity or an enumerated
  /// adapter orphan. SQLite constraints and the native ID enforce idempotence.
  /// Losing ordinary permission during a pass invalidates accepted totals,
  /// including any requests installed earlier in that pass.
  Future<ReminderReport> _reconcile(
    String owner,
    int epoch,
    bool materialize,
    bool replay,
  ) async {
    var capability = await gateway.capability();
    final native = <int, String>{
      if (capability != ReminderCapability.unsupported)
        ...await gateway.pending(),
    };
    final records = await store.deviceRecords();
    final active = {for (final record in records) record.id: record};
    var failures = 0;
    if (capability != ReminderCapability.unsupported) {
      for (final id in {...native.keys, ...active.keys}) {
        if (!_current(owner, epoch)) return _pending;
        if (active[id]?.key.owner != owner ||
            capability == ReminderCapability.permissionBlocked) {
          if (await _cancel(id)) {
            active.remove(id);
            native.remove(id);
          } else {
            failures++;
          }
        }
      }
    }
    final now = clock().toUtc();
    final until = now.add(horizon);
    final plan = owner.isEmpty
        ? (
            desired: <DesiredReminder>[],
            outside: 0,
            failures: 0,
            budgetLimited: false,
          )
        : await store.plan(owner, now, until, materialize: materialize);
    failures += plan.failures;
    var outside = plan.outside;
    var exact = 0;
    var approximate = 0;
    final oldProfilePending = active.values.any(
      (record) => record.key.owner != owner,
    );
    final orphanPending = native.keys.any((id) => !active.containsKey(id));
    if (_canSchedule(capability) && !oldProfilePending && !orphanPending) {
      final desiredKeys = plan.desired.map((request) => request.key).toSet();
      final remembered = {
        for (final record in active.values) record.key: record,
      };
      var spareForDelayed = capacity - plan.desired.length;
      for (final record in active.values.toList()) {
        if (!_current(owner, epoch)) return _pending;
        if (desiredKeys.contains(record.key)) continue;
        final due = int.tryParse(record.fingerprint.split('/').first);
        if (plan.budgetLimited &&
            record.acknowledged &&
            native[record.id] == record.fingerprint &&
            due != null &&
            due > now.millisecondsSinceEpoch &&
            due < until.millisecondsSinceEpoch &&
            await store.isStillAuthorized(record)) {
          // An incomplete search cannot prove this still-eligible effect is
          // obsolete. Retain it until a complete pass can rank it again.
          continue;
        }
        if (record.acknowledged &&
            due != null &&
            due <= now.millisecondsSinceEpoch &&
            await store.isStillAuthorized(record)) {
          if (!_current(owner, epoch)) return _pending;
          if (!native.containsKey(record.id)) {
            // The cache no longer has a pending operation. Clear metadata
            // without dismissing an alert that could already be displayed.
            await store.clear(record.id);
            active.remove(record.id);
            continue;
          }
          if (spareForDelayed > 0 &&
              native[record.id] == record.fingerprint &&
              due > now.subtract(horizon).millisecondsSinceEpoch) {
            // Leave an already accepted OS-delayed request alone. Never
            // reinstall a past request or let it displace a future request.
            spareForDelayed--;
            continue;
          }
        }
        if (await _cancel(record.id)) {
          active.remove(record.id);
          remembered.remove(record.key);
          native.remove(record.id);
        } else {
          failures++;
        }
      }
      for (final request in plan.desired) {
        if (!_current(owner, epoch)) return _pending;
        final previous = remembered[request.key];
        if (previous == null &&
            {...active.keys, ...native.keys}.length >= capacity) {
          outside++;
          continue;
        }
        if (!_canSchedule(capability)) break;
        if (!await _fresh(request, owner, epoch)) {
          if (previous != null) {
            if (await _cancel(previous.id)) {
              active.remove(previous.id);
              native.remove(previous.id);
            } else {
              failures++;
            }
          }
          continue;
        }
        var precision = capability == ReminderCapability.exact
            ? ReminderPrecision.exact
            : ReminderPrecision.approximate;
        try {
          final fingerprint = _fingerprint(request, precision);
          if (previous != null &&
              (_differentInstant(previous.fingerprint, request) ||
                  _differentInstant(native[previous.id], request))) {
            // Same-ID scheduling replaces an alarm only on success. Remove
            // obsolete timing first so failure cannot leave the old alarm live.
            if (!await _cancel(previous.id)) {
              failures++;
              continue;
            }
            native.remove(previous.id);
            active.remove(previous.id);
          }
          if (replay ||
              previous == null ||
              !previous.acknowledged ||
              previous.fingerprint != fingerprint ||
              native[previous.id] != fingerprint) {
            try {
              final installed = await _install(
                request,
                owner,
                epoch,
                precision,
                active,
              );
              if (!installed) continue;
            } on ExactReminderUnavailable {
              if (precision != ReminderPrecision.exact) rethrow;
              capability = await gateway.capability();
              if (!_canSchedule(capability)) {
                final stranded = active.values
                    .where((record) => record.key == request.key)
                    .firstOrNull;
                if (stranded != null && !await _cancel(stranded.id)) failures++;
                break;
              }
              // The exact call is the more recent evidence. Even if discovery
              // still reports exact, fall back for this pass with the same ID.
              capability = ReminderCapability.approximate;
              precision = ReminderPrecision.approximate;
              final installed = await _install(
                request,
                owner,
                epoch,
                precision,
                active,
              );
              if (!installed) continue;
            }
          }
          if (precision == ReminderPrecision.exact) {
            exact++;
          } else {
            approximate++;
          }
        } on Object {
          // A throw can occur after installing. The unacknowledged reservation
          // remains discoverable and a later same-ID retry is safe.
          failures++;
        }
      }
      if (capability == ReminderCapability.permissionBlocked) {
        // Earlier successful calls no longer represent authorized requests.
        // Failed cancellation is tracked separately as recoverable work.
        exact = approximate = 0;
        for (final record in active.values) {
          if (!_current(owner, epoch)) return _pending;
          if (!await _cancel(record.id)) failures++;
        }
      }
    }
    final state = switch ((capability, failures, approximate, exact)) {
      (ReminderCapability.unsupported, _, _, _) =>
        ReminderDeliveryState.unsupported,
      (ReminderCapability.permissionBlocked, _, _, _) =>
        ReminderDeliveryState.permissionBlocked,
      (_, > 0, _, _) => ReminderDeliveryState.failed,
      (_, _, > 0, _) => ReminderDeliveryState.approximateRequested,
      (_, _, _, > 0) => ReminderDeliveryState.exactRequested,
      _ => ReminderDeliveryState.outsideWindow,
    };
    return (
      state: state,
      exact: exact,
      approximate: approximate,
      outside: outside,
      failures: failures,
    );
  }

  /// Only the two authorized scheduling capabilities permit installation.
  bool _canSchedule(ReminderCapability capability) =>
      capability == ReminderCapability.exact ||
      capability == ReminderCapability.approximate;

  /// Distinguishes requested timing and precision without embedding private data.
  String _fingerprint(DesiredReminder request, ReminderPrecision precision) =>
      '${request.instant.millisecondsSinceEpoch}/${precision.name}';

  /// Detects obsolete timing independently of precision. A failed precision
  /// upgrade can leave a valid approximate request at the same instant.
  bool _differentInstant(String? fingerprint, DesiredReminder request) =>
      fingerprint != null &&
      int.tryParse(fingerprint.split('/').first) !=
          request.instant.millisecondsSinceEpoch;

  /// Rechecks the selected profile, exact committed snapshot, and current time
  /// after the awaited read. A clock advancing into the due minute wins.
  Future<bool> _fresh(DesiredReminder request, String owner, int epoch) async =>
      _current(owner, epoch) &&
      await store.isCurrent(request) &&
      _current(owner, epoch) &&
      request.instant.isAfter(clock());

  /// Installs a single reserved request. The second freshness check closes
  /// the SQLite-to-platform gap as tightly as the asynchronous boundary allows.
  Future<bool> _install(
    DesiredReminder request,
    String owner,
    int epoch,
    ReminderPrecision precision,
    Map<int, ReminderDeviceRecord> active,
  ) async {
    if (!await _fresh(request, owner, epoch)) return false;
    final fingerprint = _fingerprint(request, precision);
    final id = await store.reserve(request.key, fingerprint);
    active[id] = (
      id: id,
      key: request.key,
      fingerprint: fingerprint,
      acknowledged: false,
    );
    if (!await _fresh(request, owner, epoch)) {
      await _compensate(id, active);
      return false;
    }
    try {
      await gateway.schedule(id, request.instant, precision, fingerprint);
    } on Object {
      if (!_current(owner, epoch) || !await store.isCurrent(request)) {
        await _compensate(id, active);
        return false;
      }
      rethrow;
    }
    // A racing commit may have invalidated the request while the platform call
    // was in flight. Cancel before letting the queued replacement proceed.
    if (!_current(owner, epoch) ||
        !await store.isCurrent(request) ||
        !_current(owner, epoch)) {
      await _compensate(id, active);
      return false;
    }
    await store.acknowledge(id, fingerprint);
    if (!_current(owner, epoch)) {
      await _compensate(id, active);
      return false;
    }
    return true;
  }

  /// Completes stale cleanup before proceeding, or surfaces durable retry work.
  Future<void> _compensate(
    int id,
    Map<int, ReminderDeviceRecord> active,
  ) async {
    if (!await _cancel(id)) {
      throw StateError('Stale reminder cancellation is pending.');
    }
    active.remove(id);
  }

  /// Marks the effect uncertain before cancellation and clears it only after
  /// acknowledgement. If cancellation was interrupted and intent becomes
  /// eligible again, a cached pending entry cannot suppress the same-ID retry.
  Future<bool> _cancel(int id) async {
    try {
      await store.markCancellationPending(id);
      await gateway.cancel(id);
      await store.clear(id);
      return true;
    } on Object {
      return false;
    }
  }

  /// Invalidates future side effects, drains compensation, and releases streams.
  @override
  Future<void> close() async {
    _closing = true;
    _epoch++;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _draining;
    await super.close();
  }
}
