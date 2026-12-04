import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../../domain/entities/schedule/materialization_window.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';

/// Alternate presentations of the same committed placement query.
enum CalendarPage {
  /// Calendar navigation surface.
  calendar,

  /// Ordered agenda surface.
  agenda,
}

/// Optional organization restrictions, inherited by subtasks from their parent.
typedef CalendarFilters = ({String? project, String? category, String? tag});

/// Route-owned civil navigation and profile-local display preferences.
/// Does not cache business records or execute scheduling commands.
final class CalendarNavigation extends ChangeNotifier {
  /// Reads profile preferences from [storage]; [clock] supplies local today.
  CalendarNavigation(this.storage, CurrentUserProvider identity, this.clock) {
    _profiles = identity.userChanges.listen((user) => _selectOwner(user?.id));
    _selectOwner(identity.currentUser?.id);
  }

  /// Existing platform string preference adapter, independent of display mode.
  final FlutterSecureStorageWrapper storage;

  /// Wall clock, converted to device-local components for Today.
  final DateTime Function() clock;

  /// Profile listener cancelled on route disposal.
  late final StreamSubscription<Object?> _profiles;

  /// Generation rejects preference completions after disposal/profile switches.
  int _generation = 0;

  /// Selected profile, or null before onboarding.
  String? get owner => _owner;

  /// Current namespace for preference IO and calendar queries.
  String? _owner;

  /// Calendar-independent civil ordinal; never an epoch timestamp.
  int get day => _day;

  /// Absolute civil selection; only the navigation commands change this value.
  int _day = 0;

  /// Number of requested civil days; the last supported date clips the page.
  int get span => _span;

  /// Start with a single day; larger windows are chosen by the presentation.
  int _span = 1;

  /// Requests up to one month of days without enlarging engine work budgets.
  /// Dense pages may still fail explicitly and be retried with a smaller span.
  void showDays(int count) {
    RangeError.checkValueInInterval(count, 1, 31, 'count');
    _span = count;
    notifyListeners();
  }

  /// Current representation of [day].
  ScheduleCalendar get calendar => _calendar;

  /// Last loaded or committed representation; Gregorian for an unset profile.
  ScheduleCalendar _calendar = ScheduleCalendar.gregorian;

  /// Active presentation; both modes share data.
  CalendarPage get page => _page;

  /// Last loaded or committed surface for the selected profile.
  CalendarPage _page = CalendarPage.calendar;

  /// Whether preference IO is pending for this profile.
  bool get busy => _busy;

  /// Serializes preference IO without blocking civil navigation.
  bool _busy = false;

  /// Preference failures are distinct from query failures.
  String? get preferenceError => _error;

  /// Last preference-store failure for this selection, cleared on success.
  String? _error;

  /// Current organization restrictions.
  CalendarFilters get filters => _filters;

  /// Session-local restrictions, cleared when the owner changes.
  CalendarFilters _filters = (project: null, category: null, tag: null);

  /// Reverse the repository's stable placement order without regenerating.
  bool get descending => _descending;

  /// Session-local traversal order; never alters SQLite placement order.
  bool _descending = false;

  /// Civil date displayed in the chosen representation.
  CivilDate get selected => calendar.dateFromDayNumber(day);

  /// Bounded civil page. Construct both device midnights independently:
  /// a DST day need not span 24 hours. Floating bounds remain ordinals.
  MaterializationWindow get window {
    final date = ScheduleCalendar.gregorian.dateFromDayNumber(day);
    final days = span.clamp(1, ScheduleCalendar.gregorian.lastDayNumber - day + 1);
    return MaterializationWindow(
      from: DateTime(date.year, date.month, date.day),
      until: DateTime(date.year, date.month, date.day + days),
      civilFrom: day,
      civilUntil: day + days,
    );
  }

  /// Replace profile-owned state before notifying any query consumer.
  void _selectOwner(String? next) {
    if (_owner == next && _generation != 0) return;
    _owner = next;
    _span = 1;
    final token = ++_generation;
    _calendar = ScheduleCalendar.gregorian;
    _page = CalendarPage.calendar;
    _filters = (project: null, category: null, tag: null);
    _descending = false;
    _busy = next != null;
    _error = null;
    today();
    if (next != null) unawaited(_preferences(next, token));
  }

  /// Select a date expressed in the current calendar; invalid coordinates fail.
  void select(CivilDate date) {
    _day = date.dayNumber(calendar);
    notifyListeners();
  }

  /// Move by civil days, not elapsed durations. Invalid destinations fail.
  void navigate(int days) => select(calendar.dateFromDayNumber(day + days));

  /// Navigate to today's device-local civil components in either calendar.
  void today() {
    final now = clock().toLocal();
    _day = CivilDate(now.year, now.month, now.day).dayNumber(ScheduleCalendar.gregorian);
    notifyListeners();
  }

  /// Apply new organization constraints without changing the selected date.
  void filter(CalendarFilters value) {
    _filters = value;
    notifyListeners();
  }

  /// Reverse result traversal locally; no persistence operation is needed.
  void sortDescending(bool value) {
    _descending = value;
    notifyListeners();
  }

  /// Commit both display preferences without reinterpreting the selected day.
  Future<void> display(ScheduleCalendar calendar, CalendarPage page) async {
    final profile = owner;
    if (profile == null || busy) return;
    calendar.dateFromDayNumber(day);
    _busy = true;
    notifyListeners();
    await _preferences(profile, _generation, write: (calendar, page));
  }

  /// Reads or commits the namespaced display pair. Late IO cannot apply to
  /// another profile; a failed write preserves the previous display.
  Future<void> _preferences(
    String profile,
    int token, {
    (ScheduleCalendar, CalendarPage)? write,
  }) async {
    final key = 'calendar-display.v1.$profile';
    try {
      final String? encoded;
      if (write != null) {
        encoded = '${write.$1.name}/${write.$2.name}';
        await storage.write(key: key, value: encoded);
      } else {
        encoded = await storage.read(key);
      }
      if (token != _generation) return;
      if (encoded != null) {
        final parts = encoded.split('/');
        final next = ScheduleCalendar.values.byName(parts.first);
        final page = CalendarPage.values.byName(parts[1]);
        next.dateFromDayNumber(day);
        _calendar = next;
        _page = page;
      }
      _error = null;
    } catch (_) {
      if (token == _generation) _error = 'Calendar preference unavailable.';
    } finally {
      if (token == _generation) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  /// Invalidate outstanding storage reads and detach the identity listener.
  @override
  void dispose() {
    _generation++;
    unawaited(_profiles.cancel());
    super.dispose();
  }
}
