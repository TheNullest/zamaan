import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'recovery_contracts.dart';

/// Android Storage Access Framework adapter. Stores only transient, one-shot
/// reader capabilities. Choosing a destination occurs after encryption.
final class AndroidRecoveryFiles {
  /// Uses the app's in-process, scoped document channel.
  const AndroidRecoveryFiles([
    this.channel = const MethodChannel('zamaan/recovery_documents'),
  ]);

  /// Channel owned by the scoped Android document bridge.
  final MethodChannel channel;

  /// Creates an input whose native picker and read happen exactly once.
  RecoveryInput input() => _AndroidInput(channel);

  /// Returns a scoped writer which creates a new document and verifies it.
  RecoveryOutput output() => _AndroidOutput(channel);
}

/// Adapts one native picker result to the common bounded input contract.
final class _AndroidInput implements RecoveryInput {
  /// Uses the scoped activity channel [channel].
  _AndroidInput(this.channel);

  /// Single-operation bridge owned by the active Android activity.
  final MethodChannel channel;

  /// Reads the selected file once. A platform cancellation maps to an empty
  /// stream carrying a typed cancellation rather than an invalid archive.
  @override
  Stream<List<int>> openRead(RecoveryCancellation cancellation) async* {
    final Uint8List? bytes;
    try {
      bytes = await _scopedRequest<Uint8List>(
        channel,
        'read',
        null,
        cancellation,
      );
    } on PlatformException catch (error) {
      if (error.code == 'limit') throw const RecoveryInputTooLarge();
      rethrow;
    }
    if (bytes == null) throw const RecoveryInputCancelled();
    yield bytes;
  }
}

/// Bridges newly created Android provider output and verified readback status.
final class _AndroidOutput implements RecoveryOutput {
  /// Uses the scoped activity channel [channel].
  _AndroidOutput(this.channel);

  /// Single-operation bridge owned by the active Android activity.
  final MethodChannel channel;

  /// Creates a new document using SAF. Android owns the publication decision
  /// once the picker accepts; the result records the actual write/readback.
  @override
  Future<RecoveryStatus> publish(
    Uint8List encrypted,
    RecoveryCancellation cancellation,
  ) async {
    if (cancellation.requested) return RecoveryStatus.cancelled;
    final String? outcome;
    try {
      outcome = await _scopedRequest<String>(
        channel,
        'write',
        encrypted,
        cancellation,
      );
    } on RecoveryInputCancelled {
      // Cancellation before the launch frame never creates a provider file.
      return RecoveryStatus.cancelled;
    }
    return switch (outcome) {
      'verified' => RecoveryStatus.exported,
      'partial' => RecoveryStatus.exportPartial,
      'unverified' => RecoveryStatus.exportUnverified,
      'cancelled' => RecoveryStatus.cancelled,
      _ => RecoveryStatus.fileWriteFailed,
    };
  }
}

/// Forwards cooperative cancellation to the single operation on the Android
/// channel. Provider work remains owned until native cleanup is acknowledged.
Future<T?> _scopedRequest<T>(
  MethodChannel channel,
  String method,
  Object? args,
  RecoveryCancellation cancellation,
) async {
  // Give the active scene a frame to remove any revealed password before a
  // separate platform activity covers the application.
  await SchedulerBinding.instance.endOfFrame;
  if (cancellation.requested) throw const RecoveryInputCancelled();
  final dispose = cancellation.onCancel(() {
    unawaited(channel.invokeMethod<void>('cancel').catchError((Object _) {}));
  });
  try {
    return await channel.invokeMethod<T>(method, args);
  } finally {
    dispose();
  }
}
