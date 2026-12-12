import 'dart:async';

/// Admits ordinary work for one composition-owned workflow generation.
/// Instances are never reused, even when the next graph has the same owner.
final class WorkspaceGeneration {
  /// Starts an independent live workspace lifetime.
  WorkspaceGeneration();

  /// Unforgeable key local to the originating generation's admitted async chain.
  final _zoneKey = Object();

  /// Active observer shutdown callbacks, removed on cancellation.
  final _revocations = <void Function()>{};

  /// Shared wait for the last ordinary operation admitted before suspension.
  Completer<void>? _drained;

  /// Outstanding outer operations, excluding nested SQL within a permit.
  int _admitted = 0;

  /// True while the installation lease holds new work outside the gate.
  bool _suspended = false;

  /// Permanent revocation after maintenance retires this workflow generation.
  bool _revoked = false;

  /// Permits new calls and asynchronous observer publication.
  bool get available => !_suspended && !_revoked;

  /// Runs one ordinary operation or rejects stale/maintenance work. Nested
  /// awaits in an admitted transaction may drain, but detached continuations
  /// cannot reuse its zone permit after the outer future completes.
  Future<T> run<T>(Future<T> Function() action) async {
    final permit = Zone.current[_zoneKey] as _Admission?;
    if (!_revoked && permit?.active == true) return action();
    if (!available) throw StateError('The local workspace has changed.');
    final admitted = _Admission();
    _admitted++;
    try {
      return await runZoned(action, zoneValues: {_zoneKey: admitted});
    } finally {
      admitted.active = false;
      if (--_admitted == 0) {
        _drained?.complete();
        _drained = null;
      }
    }
  }

  /// Closes admission synchronously and waits for existing work to finish.
  Future<void> suspend() {
    _suspended = true;
    if (_admitted == 0) return Future.value();
    return (_drained ??= Completer<void>()).future;
  }

  /// Reopens only a generation in which maintenance made no replacement.
  void resume() {
    if (_revoked) throw StateError('The previous workspace has ended.');
    _suspended = false;
  }

  /// Permanently retires the old workflow and cancels query subscriptions.
  /// The exclusive owner calls this after draining admitted work.
  void revoke() {
    if (!_suspended || _admitted != 0) {
      throw StateError('Workspace work is active.');
    }
    _revoked = true;
    for (final notify in _revocations.toList()) {
      notify();
    }
    _revocations.clear();
  }

  /// Filters results at publication and closes observers at revocation. A
  /// stream obtained earlier also checks authority when it is first listened to.
  Stream<T> watch<T>(Stream<T> source) => Stream.multi((sink) {
    if (!available) {
      sink.addErrorSync(StateError('The local workspace has changed.'));
      sink.closeSync();
      return;
    }
    late final StreamSubscription<T> subscription;
    void revokeObserver() => sink.closeSync();
    _revocations.add(revokeObserver);
    subscription = source.listen(
      (event) {
        if (available) sink.addSync(event);
      },
      onError: (Object error, StackTrace stack) {
        if (available) sink.addErrorSync(error, stack);
      },
      onDone: sink.closeSync,
    );
    sink
      ..onPause = subscription.pause
      ..onResume = subscription.resume
      ..onCancel = () {
        _revocations.remove(revokeObserver);
        // Drift detaches a canceled query subscription synchronously. An
        // additional cancellation future changes Stream.first completion in
        // the widget test clock and keeps a committed one-shot read waiting.
        unawaited(subscription.cancel());
      };
  }, isBroadcast: source.isBroadcast);
}

/// Mutable permit shared with nested operations in one admitted async chain.
final class _Admission {
  /// Ends when the outer operation completes.
  bool active = true;
}
