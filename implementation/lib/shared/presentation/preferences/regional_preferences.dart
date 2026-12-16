import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Language preference independent of display calendar and business records.
enum WorkspaceLanguage {
  /// Defer locale resolution to the supported device locales.
  system,

  /// Render the English interface.
  english,

  /// Render the Persian interface.
  persian;

  /// Explicit override, or null to retain Flutter's device locale resolution.
  Locale? get locale => switch (this) {
    WorkspaceLanguage.system => null,
    WorkspaceLanguage.english => const Locale('en'),
    WorkspaceLanguage.persian => const Locale('fa'),
  };
}

/// Alternate presentations of the same committed placement query.
enum CalendarPage {
  /// Calendar navigation surface.
  calendar,

  /// Ordered agenda surface.
  agenda,

  /// One selected civil day.
  day,

  /// One calendar-aligned week.
  week,
}

/// Profile-local language and calendar display authority. The existing
/// calendar-display.v1 key and its calendar/page pair remain compatible;
/// language has a separate local key. Neither preference changes persisted
/// schedule coordinates, time records, filters, goals or recovery payloads.
final class RegionalPreferences extends ChangeNotifier {
  /// Observes the selected local profile using the injected string adapter.
  /// Before onboarding, language follows the device and calendar is Gregorian.
  RegionalPreferences(this._storage, CurrentUserProvider identity) {
    _profiles = identity.userChanges.listen((user) => _select(user?.id));
    _select(identity.currentUser?.id);
  }

  /// Existing replaceable presentation preference adapter.
  final FlutterSecureStorageWrapper _storage;

  /// Cancelled when the workspace graph is retired.
  late final StreamSubscription<Object?> _profiles;

  /// Current profile namespace; null before onboarding.
  String? _owner;

  /// Selection generation invalidates obsolete queued operations and results.
  int _generation = 0;

  /// Serializes reads and writes even across an away/back owner transition.
  /// A plugin write already admitted may finish only in its original namespace;
  /// the next read waits for it instead of publishing an older value.
  Future<void> _tail = Future<void>.value();

  /// Last committed language for this selection.
  WorkspaceLanguage _language = WorkspaceLanguage.system;

  /// Last committed calendar for this selection.
  ScheduleCalendar _calendar = ScheduleCalendar.gregorian;

  /// Last committed calendar surface for this selection.
  CalendarPage _page = CalendarPage.calendar;

  /// Whether this selection is loading or saving preferences.
  bool _busy = false;

  /// Whether the current selection has encountered a preference failure.
  bool _failed = false;

  /// Disallows emissions and queued writes after graph retirement.
  bool _disposed = false;

  /// Exact selected owner, never a remote account identity.
  String? get owner => _owner;

  /// Whether Settings can edit this selection.
  bool get available => owner != null;

  /// Committed language; defaults to system until the first successful load.
  WorkspaceLanguage get language => _language;

  /// Committed calendar; defaults to Gregorian until successfully loaded.
  ScheduleCalendar get calendar => _calendar;

  /// Committed full-calendar surface, independent of dashboard preview size.
  CalendarPage get page => _page;

  /// Whether preference controls should wait for the current operation.
  bool get busy => _busy;

  /// Reports a storage or decoding failure without exposing plugin details.
  bool get failed => _failed;

  /// Checks the original selection before admission and before publication.
  bool _current(String owner, int token) =>
      !_disposed && _owner == owner && _generation == token;

  /// Returns the original calendar preference key for [owner].
  String _calendarKey(String owner) => 'calendar-display.v1.$owner';

  /// Returns the independent language preference key for [owner].
  String _languageKey(String owner) => 'language-display.v1.$owner';

  /// Clears the old profile's presentation state before loading the new one.
  void _select(String? owner) {
    if (_disposed || _owner == owner) return;
    _owner = owner;
    ++_generation;
    _language = WorkspaceLanguage.system;
    _calendar = ScheduleCalendar.gregorian;
    _page = CalendarPage.calendar;
    _failed = false;
    _busy = owner != null;
    notifyListeners();
    if (owner != null) unawaited(_load(owner, _generation));
  }

  /// Queues one operation; [action] must check the token after awaiting IO.
  /// Errors unlock the same selection and preserve its last published values.
  Future<void> _enqueue(
    String owner,
    int token,
    Future<void> Function() action,
  ) {
    final operation = _tail.then((_) async {
      if (!_current(owner, token)) return;
      try {
        await action();
      } catch (_) {
        if (_current(owner, token)) _failed = true;
      } finally {
        if (_current(owner, token)) {
          _busy = false;
          notifyListeners();
        }
      }
    });
    _tail = operation;
    return operation;
  }

  /// Decodes both keys before publishing either value. A malformed stored
  /// pair is reported rather than silently rewritten or partially applied.
  Future<void> _load(String owner, int token) =>
      _enqueue(owner, token, () async {
        final savedLanguage = await _storage.read(_languageKey(owner));
        if (!_current(owner, token)) return;
        final savedCalendar = await _storage.read(_calendarKey(owner));
        if (!_current(owner, token)) return;
        final language = savedLanguage == null
            ? WorkspaceLanguage.system
            : WorkspaceLanguage.values.byName(savedLanguage);
        var calendar = ScheduleCalendar.gregorian;
        var page = CalendarPage.calendar;
        if (savedCalendar != null) {
          final parts = savedCalendar.split('/');
          if (parts.length != 2) {
            throw const FormatException('Invalid calendar preference.');
          }
          calendar = ScheduleCalendar.values.byName(parts[0]);
          page = CalendarPage.values.byName(parts[1]);
        }
        _language = language;
        _calendar = calendar;
        _page = page;
        _failed = false;
      });

  /// Retries saved preferences without writing the fallback values.
  Future<void> retry() async {
    final owner = _owner;
    if (_disposed || owner == null || busy) return;
    _busy = true;
    _failed = false;
    notifyListeners();
    await _load(owner, _generation);
  }

  /// Persists language before publishing it; failed writes keep the current
  /// locale and the enclosing route's editable draft.
  Future<void> setLanguage(WorkspaceLanguage language) async {
    final owner = _owner;
    if (_disposed || owner == null || busy) return;
    final token = _generation;
    _busy = true;
    _failed = false;
    notifyListeners();
    await _enqueue(owner, token, () async {
      await _storage.write(key: _languageKey(owner), value: language.name);
      if (_current(owner, token)) _language = language;
    });
  }

  /// Commits calendar and page together using the existing storage format.
  /// Settings omits [page] to preserve the last selected calendar surface.
  Future<void> setCalendar(
    ScheduleCalendar calendar, {
    CalendarPage? page,
  }) async {
    final owner = _owner;
    if (_disposed || owner == null || busy) return;
    final token = _generation;
    final nextPage = page ?? _page;
    _busy = true;
    _failed = false;
    notifyListeners();
    await _enqueue(owner, token, () async {
      await _storage.write(
        key: _calendarKey(owner),
        value: '${calendar.name}/${nextPage.name}',
      );
      if (_current(owner, token)) {
        _calendar = calendar;
        _page = nextPage;
      }
    });
  }

  /// Invalidates pending work and detaches the profile subscription.
  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    unawaited(_profiles.cancel());
    super.dispose();
  }
}

/// Exposes the one workspace-owned regional preference to routed views.
final class RegionalPreferenceScope
    extends InheritedNotifier<RegionalPreferences> {
  /// Isolated view hosts may omit the preference authority.
  const RegionalPreferenceScope({
    super.key,
    required RegionalPreferences? preferences,
    required super.child,
  }) : super(notifier: preferences);

  /// Observes committed preference changes while retaining the routed state.
  static RegionalPreferences? watch(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<RegionalPreferenceScope>()
      ?.notifier;
}

/// Keeps the MaterialApp subtree at a stable position while locale changes.
/// Both the startup/recovery navigator and the workspace router use this owner.
final class RegionalLocaleBuilder extends StatelessWidget {
  /// An explicit [overrideLocale] remains available for isolated render tests.
  const RegionalLocaleBuilder({
    super.key,
    required this.preferences,
    this.overrideLocale,
    required this.builder,
  });

  /// Workspace-owned notifier, absent before a workspace opens.
  final RegionalPreferences? preferences;

  /// Explicit render override; never persisted by this widget.
  final Locale? overrideLocale;

  /// Builds the same app subtree with the current effective locale.
  final Widget Function(BuildContext, Locale?) builder;

  /// Observes preferences without rebuilding a router or replacing navigation.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([preferences]),
    builder: (context, _) =>
        builder(context, overrideLocale ?? preferences?.language.locale),
  );
}
