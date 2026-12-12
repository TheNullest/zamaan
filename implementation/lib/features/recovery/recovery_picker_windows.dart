import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'recovery_access.dart';
import 'recovery_contracts.dart';
import 'recovery_files_windows.dart';

/// Binds the runner's open/save dialogs to the existing one-shot adapters.
const RecoveryFiles windowsRecoveryFiles = (
  input: _WindowsPickedInput.new,
  output: _WindowsPickedOutput.new,
);

/// Window-owned native dialog channel. The path never enters recovery UI state.
const _picker = MethodChannel('zamaan/recovery_picker');

/// Opens the selected file once, during engine preparation.
final class _WindowsPickedInput implements RecoveryInput {
  /// Creates a fresh, stateless boundary for one preparation attempt.
  const _WindowsPickedInput();

  /// Waits for the native dialog to close, then scopes the read to its path.
  @override
  Stream<List<int>> openRead(RecoveryCancellation cancellation) async* {
    // The modal Shell loop can delay Flutter's next frame. First let Flutter
    // remove the password form and paint the picker progress on its owner.
    await SchedulerBinding.instance.endOfFrame;
    if (cancellation.requested) throw const RecoveryInputCancelled();
    final path = await _picker.invokeMethod<String>('open');
    if (path == null || cancellation.requested) {
      throw const RecoveryInputCancelled();
    }
    yield* WindowsRecoveryInput(File(path)).openRead(cancellation);
  }
}

/// Selects a new destination only after the engine has sealed the archive.
final class _WindowsPickedOutput implements RecoveryOutput {
  /// Creates a fresh, stateless boundary for one export attempt.
  const _WindowsPickedOutput();

  /// Waits for native selection and forwards the exact encrypted bytes to
  /// create-only publication. The selected path is never retained.
  @override
  Future<RecoveryStatus> publish(
    Uint8List encrypted,
    RecoveryCancellation cancellation,
  ) async {
    // Paint the real publication phase before the owner window goes modal.
    await SchedulerBinding.instance.endOfFrame;
    if (cancellation.requested) return RecoveryStatus.cancelled;
    final path = await _picker.invokeMethod<String>('save');
    if (path == null || cancellation.requested) return RecoveryStatus.cancelled;
    return WindowsRecoveryOutput(File(path)).publish(encrypted, cancellation);
  }
}
