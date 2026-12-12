import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';

import 'recovery_contracts.dart';
import 'recovery_files.dart';
import 'recovery_picker_unsupported.dart'
    if (dart.library.io) 'recovery_picker_windows.dart';

/// One-installation file factories. Each attempt obtains a fresh scoped picker.
typedef RecoveryFiles = ({
  RecoveryInput Function() input,
  RecoveryOutput Function() output,
});

/// Why the application may or may not offer recovery for this build.
enum RecoveryAccess {
  /// Explicit synthetic evaluation in a separate native installation.
  evaluation,

  /// Native delivery is possible once release gates are approved.
  productionGated,

  /// The current runtime has no supported recovery file/ownership boundary.
  unsupported,
}

/// Build-time recovery activation and the private store it is allowed to use.
final class RecoveryConfiguration {
  /// An evaluation [slot] is mandatory when [access] enables recovery.
  const RecoveryConfiguration(this.access, {this.slot});

  /// Release/runtime decision used before the routed graph exists.
  final RecoveryAccess access;

  /// Path component identifying the disposable SQLite and preference namespace.
  final String? slot;

  /// Resolves the build decision before any database or reminder work.
  /// Android requires a separate application ID so its notification requests
  /// and private storage cannot share the production app's ownership.
  static Future<RecoveryConfiguration> fromBuild() async {
    const requested = String.fromEnvironment('ZAMAAN_RECOVERY_SANDBOX');
    final platform = defaultTargetPlatform;
    if (requested.isEmpty || kIsWeb || platform != TargetPlatform.android) {
      return decide(platform: platform, web: kIsWeb, requested: requested);
    }
    final String package;
    try {
      package = (await PackageInfo.fromPlatform()).packageName;
    } catch (_) {
      return const RecoveryConfiguration(RecoveryAccess.productionGated);
    }
    return decide(
      platform: platform,
      web: false,
      requested: requested,
      androidPackage: package,
    );
  }

  /// Pure build policy. [requested] is a compile-time value at the real entry
  /// point. [androidPackage] is read from the installed package on Android.
  static RecoveryConfiguration decide({
    required TargetPlatform platform,
    required bool web,
    required String requested,
    String? androidPackage,
  }) {
    if (web ||
        (platform != TargetPlatform.windows &&
            platform != TargetPlatform.android)) {
      return const RecoveryConfiguration(RecoveryAccess.unsupported);
    }
    final validSlot =
        RegExp(r'^[a-z0-9][a-z0-9-]{0,31}$').matchAsPrefix(requested)?.end ==
        requested.length;
    final isolated =
        platform == TargetPlatform.windows ||
        (requested == 'android' &&
            androidPackage == 'com.rohaan.zamaan.recoveryevaluation');
    if (!validSlot || !isolated) {
      return const RecoveryConfiguration(RecoveryAccess.productionGated);
    }
    return RecoveryConfiguration(RecoveryAccess.evaluation, slot: requested);
  }

  /// Native picker capability, only supplied to an enabled recovery scene.
  RecoveryFiles? get files => switch ((access, defaultTargetPlatform)) {
    (RecoveryAccess.evaluation, TargetPlatform.windows) => windowsRecoveryFiles,
    (RecoveryAccess.evaluation, TargetPlatform.android) => (
      input: const AndroidRecoveryFiles().input,
      output: const AndroidRecoveryFiles().output,
    ),
    _ => null,
  };
}

/// Keeps disposable Windows and Android presentation preferences separate from
/// the ordinary secure-storage files. This map never contains recovery secrets.
final class RecoveryEvaluationPreferences
    implements FlutterSecureStorageWrapper {
  /// Owns display preferences for the running evaluation process only.
  final _values = <String, String>{};

  /// Supplies the value for the requested profile preference key, if any.
  @override
  Future<String?> read(String key) async => _values[key];

  /// Updates the evaluation display preference without using platform storage.
  @override
  Future<void> write({required String key, required String value}) async {
    _values[key] = value;
  }
}
