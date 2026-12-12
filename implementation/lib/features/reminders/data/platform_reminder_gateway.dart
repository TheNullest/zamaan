import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../application/reminder_contracts.dart';

/// Adapts the pinned plugin only on Android. Other targets expose explicit
/// unsupported capability until their installation and cancellation are verified.
final class PlatformReminderGateway
    implements ReminderGateway, ReminderSettingsGateway {
  /// Owns the lazy plugin initialization for this installation.
  PlatformReminderGateway();

  /// Stable channel for OS-managed reminder delivery preferences.
  static const _channel = 'zamaan_reminders';

  /// Namespace marker for filtering native pending requests without private data.
  static const _prefix = 'zamaan.reminder/v1/';

  /// Contextual app settings handler supplied by the normal Android activity.
  static const _settings = MethodChannel('zamaan/reminder_settings');

  /// Plugin facade initialized on the first Android operation only.
  final _plugin = FlutterLocalNotificationsPlugin();

  /// Shares concurrent initialization and clears failed initialization for retry.
  Future<AndroidFlutterLocalNotificationsPlugin>? _initializing;

  /// This phase verifies the Dart adapter contract for Android only.
  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Initializes on demand, without triggering platform permission dialogs.
  Future<AndroidFlutterLocalNotificationsPlugin> _android() {
    if (!_supported) {
      throw UnsupportedError('Notification scheduling is unavailable.');
    }
    return _initializing ??= _initialize();
  }

  /// Obtains the Android plugin, or returns an explicit recoverable failure.
  Future<AndroidFlutterLocalNotificationsPlugin> _initialize() async {
    try {
      final result = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_reminder'),
        ),
      );
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (result != true || android == null) {
        throw StateError('Android notifications could not initialize.');
      }
      return android;
    } on Object {
      _initializing = null;
      rethrow;
    }
  }

  /// Reads ordinary permission, channel policy and exact-alarm availability.
  @override
  Future<ReminderCapability> capability() async {
    if (!_supported) return ReminderCapability.unsupported;
    final android = await _android();
    final channels = await android.getNotificationChannels();
    if (await android.areNotificationsEnabled() != true ||
        (channels?.any(
              (channel) =>
                  channel.id == _channel &&
                  channel.importance == Importance.none,
            ) ??
            false)) {
      return ReminderCapability.permissionBlocked;
    }
    return await android.canScheduleExactNotifications() == true
        ? ReminderCapability.exact
        : ReminderCapability.approximate;
  }

  /// Invokes the OS notification prompt only through a contextual user action.
  @override
  Future<void> requestNotifications() async {
    if (_supported) {
      final android = await _android();
      if (await android.areNotificationsEnabled() != true) {
        await android.requestNotificationsPermission();
      }
    }
  }

  /// Opens exact-alarm permission settings only after an explicit user action
  /// and only if ordinary notifications are already available.
  @override
  Future<void> requestExactAlarms() async {
    if (await capability() == ReminderCapability.approximate) {
      await (await _android()).requestExactAlarmsPermission();
    }
  }

  /// Opens notification settings only on the supported Android target. The
  /// app lifecycle observes any capability change once the user returns.
  @override
  Future<void> openNotificationSettings() async {
    if (_supported) await _settings.invokeMethod<void>('openNotifications');
  }

  /// Returns engine-owned pending IDs from the plugin cache. A cache entry is
  /// neither kernel-alarm evidence nor a delivery receipt. Targets that have
  /// no Zamaan scheduling adapter have no platform queue to enumerate.
  @override
  Future<Map<int, String>> pending() async {
    if (!_supported) return const {};
    await _android();
    final pending = await _plugin.pendingNotificationRequests();
    return {
      for (final entry in pending)
        if (entry.payload case final payload? when payload.startsWith(_prefix))
          entry.id: payload.substring(_prefix.length),
    };
  }

  /// Sends one UTC request. A named UTC coordinate preserves the resolved
  /// instant. A permission change between the plugin's native permission check
  /// and the AlarmManager call produces the same typed fallback signal.
  @override
  Future<void> schedule(
    int id,
    DateTime instant,
    ReminderPrecision precision,
    String fingerprint,
  ) async {
    final android = await _android();
    try {
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(instant, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channel,
            'Reminders',
            channelDescription: 'Scheduled Zamaan reminders',
          ),
        ),
        title: 'Zamaan',
        body: 'You have a reminder.',
        payload: '$_prefix$fingerprint',
        androidScheduleMode: precision == ReminderPrecision.exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } on PlatformException catch (error) {
      if (precision == ReminderPrecision.exact &&
          (error.code == 'exact_alarms_not_permitted' ||
              await _lostExactAccess(android))) {
        throw const ExactReminderUnavailable();
      }
      rethrow;
    }
  }

  /// Looks for actual capability loss after a generic platform exception.
  /// Failed probes leave the original platform exception with its caller.
  Future<bool> _lostExactAccess(
    AndroidFlutterLocalNotificationsPlugin android,
  ) async {
    try {
      return await android.canScheduleExactNotifications() == false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Cancels pending or displayed work with this same device ID.
  @override
  Future<void> cancel(int id) async {
    await _android();
    await _plugin.cancel(id: id);
  }
}
