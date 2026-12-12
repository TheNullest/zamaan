import 'dart:typed_data';

import 'package:bloc/bloc.dart';

import 'recovery_access.dart';
import 'recovery_engine.dart';

/// Observable phases. Each progress phase corresponds to a real engine or
/// file-boundary call. Transaction checkpoints stay private to the engine.
enum RecoveryStep {
  /// Installation-wide scope and available actions.
  overview,

  /// Exact password entry for a new standalone export.
  exportPassword,

  /// Exact password entry before opening the source picker.
  restorePassword,

  /// Independent password entry for the optional destination backup.
  safetyPassword,

  /// The engine captures, validates and seals a snapshot.
  encrypting,

  /// The file boundary is selecting, publishing or verifying encrypted output.
  publishing,

  /// The scoped source picker/reader owns the request.
  reading,

  /// The engine authenticates and validates the bytes it has read.
  validating,

  /// The engine binds a validated candidate and landing profile to storage.
  reviewing,

  /// Candidate metadata, landing profile and optional safety backup.
  candidate,

  /// Deliberate confirmation of one exact engine review.
  confirmation,

  /// Replacement is underway, including any required reload/reconciliation.
  restoring,

  /// Reopens/verifies storage without repeating replacement.
  resolving,

  /// Reconciles only current reminder intent.
  reminders,

  /// Displays the acknowledged disposition of the operation.
  outcome,
}

/// UI phase and typed disposition. No route, file path or secret is retained.
typedef RecoveryViewState = ({RecoveryStep step, RecoveryStatus? status});

/// Sole presentation owner for one recovery scene, above profile navigation.
/// The engine remains authoritative for file, candidate and storage decisions.
final class RecoveryCubit extends Cubit<RecoveryViewState> {
  /// Binds the installation [engine] and fresh native [files] factories.
  RecoveryCubit(this._engine, this._files)
    : super((step: RecoveryStep.overview, status: null));

  /// Installation lifetime, independent of routed workspace generations.
  final RecoveryEngine _engine;

  /// Neither adapter nor picker path escapes its operation.
  final RecoveryFiles _files;

  /// The current cooperative request; completion clears it before publishing.
  RecoveryCancellation? _cancellation;

  /// In-flight work is drained before the scene can be finally disposed.
  Future<void>? _operation;

  /// Engine-issued authenticated data, retained only while reviewing or
  /// recovering from an explicitly retryable disposition.
  RecoveryCandidate? _candidate;

  /// Selected authenticated source ID, scoped to [_candidate].
  String? _landing;

  /// Exact destination evidence that the final confirmation must submit.
  RecoveryReview? _review;

  /// Most recent safety backup result for this candidate.
  RecoveryStatus? _safety;

  /// Exact destination requested for the safety export, retained on success
  /// only while renewed reviews match its verified snapshot.
  RecoveryReview? _safetyReview;

  /// Each new confirmation requires an explicit waiver if safety failed or
  /// the verified copy is older than the reviewed destination.
  bool _mustResolveSafety = false;

  /// Distinguishes export retry from candidate-review retry after a blocker.
  bool _retryExport = false;

  /// Remains true until the engine allows the workspace to be exposed again.
  bool _unresolved = false;

  /// True after the resolver reopens storage without a replacement receipt.
  bool _resolvedWithoutReceipt = false;

  /// Latest independent reminder retry; never supersedes a data restore result.
  RecoveryStatus? _reminderOutcome;

  /// Authenticated metadata can be presented only after preparation completes.
  RecoveryCandidate? get candidate => _candidate;

  /// Selected profile from the candidate, if one has been chosen.
  String? get landing => _landing;

  /// The review used for the count, fresh-store wording and final submit.
  RecoveryReview? get review => _review;

  /// Result of a separate destination safety backup, if attempted.
  RecoveryStatus? get safety => _safety;

  /// Whether a verified archive was saved for an earlier destination state.
  bool get safetyOutdated =>
      _safety == RecoveryStatus.exported && _safetyReview == null;

  /// Indicates that final confirmation requires resolving the safety attempt.
  bool get mustResolveSafety => _mustResolveSafety;

  /// Indicates that only storage resolution or process restart can proceed.
  bool get unresolved => _unresolved;

  /// Whether storage is verified while the previous acknowledgement is unknown.
  bool get resolvedWithoutReceipt => _resolvedWithoutReceipt;

  /// A timer rejection during preparation refers to the archive, never the
  /// destination. The source must be rejected without offering local controls.
  bool get sourceTimer =>
      state.step == RecoveryStep.outcome &&
      state.status == RecoveryStatus.runningTimer &&
      !_retryExport &&
      _candidate == null;

  /// Status of the independent reminder pass requested from the result view.
  RecoveryStatus? get reminderOutcome => _reminderOutcome;

  /// Prevents any second operation from acquiring the scene.
  bool get busy => switch (state.step) {
    RecoveryStep.encrypting ||
    RecoveryStep.publishing ||
    RecoveryStep.reading ||
    RecoveryStep.validating ||
    RecoveryStep.reviewing ||
    RecoveryStep.restoring ||
    RecoveryStep.resolving ||
    RecoveryStep.reminders => true,
    _ => false,
  };

  /// Cancellation is presented only on flows whose safe boundary is observable.
  bool get canCancel => _cancellation != null && !_cancellation!.requested;

  /// Opens a standalone export or source preparation password form.
  void begin({required bool restore}) {
    if (busy || _unresolved || state.step != RecoveryStep.overview) return;
    _retryExport = !restore;
    _show(restore ? RecoveryStep.restorePassword : RecoveryStep.exportPassword);
  }

  /// Starts an independent safety export and invalidates the previous review.
  void beginSafety() {
    if (state.step != RecoveryStep.candidate || _review?.freshStore != false) {
      return;
    }
    _safetyReview = _review;
    _review = null;
    _mustResolveSafety = true;
    _show(RecoveryStep.safetyPassword);
  }

  /// Cancels the password form. A chosen safety export still needs a decision.
  void leavePassword() {
    switch (state.step) {
      case RecoveryStep.safetyPassword:
        _safety = RecoveryStatus.cancelled;
        _safetyReview = null;
        _run(RecoveryStep.reviewing, () => _refreshReview());
      case RecoveryStep.exportPassword || RecoveryStep.restorePassword:
        reset();
      default:
        return;
    }
  }

  /// Takes the exact, already confirmed [password] for this attempt only.
  /// The Future owns it through the engine call; neither state nor the next
  /// safety-backup form can retrieve it.
  void submitPassword(String password) {
    switch (state.step) {
      case RecoveryStep.exportPassword:
      case RecoveryStep.safetyPassword:
        final safety = state.step == RecoveryStep.safetyPassword;
        final cancellation = _cancellation = RecoveryCancellation();
        _run(RecoveryStep.encrypting, () async {
          final result = await _engine.export(
            _ObservedOutput(
              _files.output,
              () => _show(RecoveryStep.publishing),
            ),
            password,
            cancellation,
            safetyReview: safety ? _safetyReview : null,
          );
          // The picker acknowledgement ends the engine's use of the secret.
          password = '';
          _cancellation = null;
          if (safety) {
            _safety = result.status;
            _mustResolveSafety = result.status != RecoveryStatus.exported;
            if (_mustResolveSafety) _safetyReview = null;
            _retryExport = false;
            await _refreshReview();
          } else {
            _show(RecoveryStep.outcome, result.status);
          }
        });
      case RecoveryStep.restorePassword:
        final cancellation = _cancellation = RecoveryCancellation();
        _run(RecoveryStep.reading, () async {
          final result = await _engine.prepare(
            _ObservedInput(_files.input, () => _show(RecoveryStep.validating)),
            password,
            cancellation,
          );
          // Only the validated candidate is needed during destination review.
          password = '';
          _cancellation = null;
          final candidate = result.value;
          if (candidate == null) {
            _show(RecoveryStep.outcome, result.status);
            return;
          }
          _candidate = candidate;
          _landing = candidate.sourceProfile;
          await _refreshReview();
        });
      default:
        return;
    }
  }

  /// Requests safe cancellation and waits for the real terminal disposition.
  void cancel() {
    if (!canCancel) return;
    _cancellation!.cancel();
    _show(state.step, RecoveryStatus.cancelled);
  }

  /// Binds [id] to new destination evidence, discarding any previous review.
  void chooseLanding(String id) {
    if (state.step != RecoveryStep.candidate ||
        _landing == id ||
        _candidate?.profiles.any((profile) => profile.id == id) != true) {
      return;
    }
    _landing = id;
    _run(RecoveryStep.reviewing, () => _refreshReview());
  }

  /// Refreshes the retained candidate after a stale destination or timer.
  /// Export retry always asks for a new password entry.
  void retryReview() {
    if (busy || _unresolved) return;
    if (_retryExport && state.status == RecoveryStatus.runningTimer) {
      _show(RecoveryStep.exportPassword);
    } else if (_candidate != null) {
      _run(RecoveryStep.reviewing, () => _refreshReview());
    }
  }

  /// Obtains fresh evidence for the current [candidate] and [landing].
  Future<void> _refreshReview() async {
    _review = null;
    final selected = _landing;
    if (selected == null) {
      _show(RecoveryStep.candidate);
      return;
    }
    _show(RecoveryStep.reviewing);
    final result = await _engine.review(_candidate!, landingProfile: selected);
    _review = result.value;
    final current = _review;
    final saved = _safetyReview;
    if (current != null &&
        saved != null &&
        !saved.coversSameDestinationAs(current)) {
      // Publication can succeed after ordinary commands have changed the
      // store. Keep that outcome while requiring a new backup or a waiver.
      _safetyReview = null;
      _mustResolveSafety = true;
    }
    _show(
      RecoveryStep.candidate,
      result.status == RecoveryStatus.ready ? null : result.status,
    );
  }

  /// Opens final confirmation with the current exact [review]. The user must
  /// explicitly waive any unsuccessful safety export before proceeding.
  void confirmScope({required bool withoutSafety}) {
    if (state.step != RecoveryStep.candidate || _review == null) return;
    if (_mustResolveSafety && !withoutSafety) return;
    _show(RecoveryStep.confirmation);
  }

  /// Returns to the same review without performing any replacement.
  void leaveConfirmation() {
    if (state.step == RecoveryStep.confirmation) _show(RecoveryStep.candidate);
  }

  /// Consumes the exact displayed [confirmed] review before the first await.
  /// The engine advances through destructive and acknowledgement stages without
  /// interruption from route disposal. No late callback can submit it twice.
  void restore(RecoveryReview confirmed) {
    if (state.step != RecoveryStep.confirmation ||
        !identical(confirmed, _review)) {
      return;
    }
    _review = null;
    _run(RecoveryStep.restoring, () async {
      final result = await _engine.restore(confirmed, RecoveryCancellation());
      final status = result.status;
      _unresolved = status == RecoveryStatus.outcomeUnknown;
      if (status != RecoveryStatus.destinationChanged &&
          status != RecoveryStatus.runningTimer &&
          status != RecoveryStatus.storageBusy &&
          status != RecoveryStatus.reminderCleanupBlocked) {
        _clearCandidate();
      }
      _show(RecoveryStep.outcome, status);
    });
  }

  /// Asks the engine to verify storage without a second destructive operation.
  void resolveStorage() {
    if (state.step != RecoveryStep.outcome || !_unresolved) return;
    _run(RecoveryStep.resolving, () async {
      final result = await _engine.resolveStorage();
      _resolvedWithoutReceipt = result.status == RecoveryStatus.ready;
      _unresolved = !_resolvedWithoutReceipt;
      _show(RecoveryStep.outcome, RecoveryStatus.outcomeUnknown);
    });
  }

  /// Retries delivery reconciliation and preserves the verified data result.
  void retryReminders() {
    if (state.step != RecoveryStep.outcome ||
        state.status != RecoveryStatus.restoredReminderPending ||
        _reminderOutcome == RecoveryStatus.ready) {
      return;
    }
    _run(RecoveryStep.reminders, () async {
      _reminderOutcome = (await _engine.retryReminders()).status;
      _show(RecoveryStep.outcome, RecoveryStatus.restoredReminderPending);
    });
  }

  /// Discards reviewed data and reopens the initial scope explanation.
  void reset() {
    if (busy || _unresolved) return;
    _clearCandidate();
    _retryExport = false;
    _resolvedWithoutReceipt = false;
    _reminderOutcome = null;
    _show(RecoveryStep.overview);
  }

  /// Drops references to archive data and exact destination rows together.
  void _clearCandidate() {
    _candidate = null;
    _landing = null;
    _review = null;
    _safety = null;
    _safetyReview = null;
    _mustResolveSafety = false;
  }

  /// Holds operation ownership even if a parent forcibly disposes the scene.
  /// UI updates are synchronous at transitions, so repeated submissions cannot
  /// enter the engine while a previous command is pending.
  void _run(RecoveryStep step, Future<void> Function() body) {
    if (isClosed || busy) return;
    _show(step);
    final pending = body();
    _operation = pending;
    pending.whenComplete(() {
      if (identical(_operation, pending)) _operation = null;
    });
  }

  /// Publishes an observed phase. While busy, a cancelled code means only
  /// that cancellation has been requested, never that the operation ended.
  void _show(RecoveryStep step, [RecoveryStatus? status]) {
    if (!isClosed) emit((step: step, status: status));
  }

  /// Cooperatively releases an active picker and drains the current operation.
  /// A confirmed replacement receives no cancellation from scene disposal.
  @override
  Future<void> close() async {
    _cancellation?.cancel();
    await super.close();
    await _operation;
    _operation = null;
    _cancellation = null;
    _clearCandidate();
  }
}

/// Observes source stream completion without reading the document a second time.
final class _ObservedInput implements RecoveryInput {
  /// [completed] fires when all selected bytes have reached the engine.
  const _ObservedInput(this._open, this._completed);

  /// Creates the one-shot input inside the engine's read error boundary.
  final RecoveryInput Function() _open;

  /// Advances the scene to authentication and semantic validation.
  final void Function() _completed;

  /// Forwards the exact chunks, typed errors and cancellation scope.
  @override
  Stream<List<int>> openRead(RecoveryCancellation cancellation) async* {
    yield* _open().openRead(cancellation);
    if (!cancellation.requested) _completed();
  }
}

/// Observes the moment an encrypted archive reaches the output boundary.
final class _ObservedOutput implements RecoveryOutput {
  /// [publishing] fires before the native picker launches.
  const _ObservedOutput(this._open, this._publishing);

  /// Creates the output inside the engine's publication error boundary.
  final RecoveryOutput Function() _open;

  /// Advances the scene to destination selection and verified publication.
  final void Function() _publishing;

  /// Forwards the encrypted bytes and preserves the adapter's exact status.
  @override
  Future<RecoveryStatus> publish(
    Uint8List encrypted,
    RecoveryCancellation cancellation,
  ) async {
    _publishing();
    return _open().publish(encrypted, cancellation);
  }
}
