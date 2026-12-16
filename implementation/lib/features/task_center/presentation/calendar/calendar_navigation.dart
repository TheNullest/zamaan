import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

import '../../domain/entities/schedule/materialization_window.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';

import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';

export 'package:zamaan/shared/presentation/preferences/regional_preferences.dart'
    show CalendarPage;

/// Optional organization restrictions, inherited by subtasks from their parent.
typedef CalendarFilters = ({String? project, String? category, String? tag});

/// Route-owned civil navigation and profile-local display preferences.
/// Does not cache business records or execute scheduling commands.
final class CalendarNavigation extends ChangeNotifier {
  /// Reads profile preferences from [regional] when composed, or [storage] in
  /// standalone hosts; [clock] supplies local today. [initialSpan] is the
  /// explicit day count for hosts without [preferences].
  CalendarNavigation(
    this.storage,
    CurrentUserProvider identity,
    this.clock, {
    this.preferences,
    this.regional,
    this.initialSpan = 1,
  }) {
    RangeError.checkValueInInterval(initialSpan, 1, 31, 'initialSpan');
    preferences?.addListener(_modeChanged);
    regional?.addListener(_regionalChanged);
    _profiles = identity.userChanges.listen((user) => _selectOwner(user?.id));
    _selectOwner(identity.currentUser?.id);
  }

  /// When supplied by the route, enables aligned workspace windows. Low-level
  /// consumers can still request explicit E1 spans through [showDays].
  final DisplayPreferences? preferences;

  /// Shared profile authority in production. Standalone tests may use the
  /// original injected storage path without a second production writer.
  final RegionalPreferences? regional;

  /// Reads shared preferences only when they belong to the same selection.
  RegionalPreferences? get _shared =>
      regional?.owner == owner ? regional : null;

  /// Last shared display pair; loading/language notifications do not leave
  /// a deliberately narrowed recovery window.
  (ScheduleCalendar, CalendarPage)? _observedRegional;

  /// Updates the projection for a changed display pair without changing day.
  void _regionalChanged() {
    final shared = _shared;
    if (shared == null) return;
    final pair = (shared.calendar, shared.page);
    if (pair != _observedRegional) {
      _observedRegional = pair;
      _singleDay = false;
    }
    notifyListeners();
  }

  /// Explicit window size restored when the observed profile changes.
  final int initialSpan;

  /// Whether advanced controls and their stored page are currently effective.
  bool get advanced => preferences?.mode == DisplayMode.advanced;

  /// Simple mode always opens a month unless recovering a failed wider query.
  CalendarPage get visiblePage => _singleDay
      ? CalendarPage.day
      : advanced
      ? page
      : CalendarPage.calendar;

  /// Transient recovery does not overwrite the preferred page.
  bool _singleDay = false;

  /// Retry a failed window around the same selected date at minimum cost.
  void narrow() {
    _singleDay = true;
    notifyListeners();
  }

  /// Restore the preferred window once the user chooses to leave recovery.
  void restoreWindow() {
    _singleDay = false;
    notifyListeners();
  }

  /// Rebuild on preference notifications; the Cubit compares effective bounds.
  void _modeChanged() => notifyListeners();

  /// ISO Monday starts the Gregorian grid; Saturday starts the Jalali grid.
  int offset(int ordinal) =>
      (ordinal + (calendar == ScheduleCalendar.jalali ? 5 : 3)) % 7;

  /// First ordinal actually queried; never interpret an ordinal as an instant.
  int get first => preferences == null
      ? day
      : switch (visiblePage) {
          CalendarPage.calendar => day - selected.day + 1,
          CalendarPage.week => (day - offset(day)).clamp(
            calendar.firstDayNumber,
            day,
          ),
          _ => day,
        };

  /// Destination for a page arrow, or null at the representation boundary.
  /// Month steps clamp the selected day to the real destination month length.
  int? step(int direction) {
    if (visiblePage == CalendarPage.calendar) {
      final anchor = direction < 0 ? first - 1 : first + span;
      if (anchor < calendar.firstDayNumber || anchor > calendar.lastDayNumber) {
        return null;
      }
      final date = calendar.dateFromDayNumber(anchor);
      return CivilDate(
        date.year,
        date.month,
        selected.day.clamp(1, calendar.daysInMonth(date.year, date.month)),
      ).dayNumber(calendar);
    }
    final target = day + direction * (visiblePage == CalendarPage.day ? 1 : 7);
    return target.clamp(calendar.firstDayNumber, calendar.lastDayNumber) == day
        ? null
        : target.clamp(calendar.firstDayNumber, calendar.lastDayNumber);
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
  int get span => preferences == null
      ? _span
      : switch (visiblePage) {
          CalendarPage.calendar => calendar.daysInMonth(
            selected.year,
            selected.month,
          ),
          CalendarPage.week => (7 - offset(first)).clamp(
            1,
            calendar.lastDayNumber - first + 1,
          ),
          CalendarPage.agenda => 7.clamp(1, calendar.lastDayNumber - first + 1),
          CalendarPage.day => 1,
        };

  /// Explicit window size for bounded consumers of the calendar projection.
  late int _span = initialSpan;

  /// Requests up to one month of days without enlarging engine work budgets.
  /// Dense pages may still fail explicitly and be retried with a smaller span.
  void showDays(int count) {
    RangeError.checkValueInInterval(count, 1, 31, 'count');
    _span = count;
    notifyListeners();
  }

  /// Preferred calendar, even when a retained civil day lies outside it.
  ScheduleCalendar get preferredCalendar => _shared?.calendar ?? _calendar;

  /// Current representation of [day]. If an external preference change cannot
  /// represent this retained ordinal, show Gregorian rather than moving the day.
  ScheduleCalendar get calendar {
    final preferred = preferredCalendar;
    return day >= preferred.firstDayNumber && day <= preferred.lastDayNumber
        ? preferred
        : ScheduleCalendar.gregorian;
  }

  /// Last loaded or committed representation; Gregorian for an unset profile.
  ScheduleCalendar _calendar = ScheduleCalendar.gregorian;

  /// Active presentation; both modes share data.
  CalendarPage get page => _shared?.page ?? _page;

  /// Last loaded or committed surface for the selected profile.
  CalendarPage _page = CalendarPage.calendar;

  /// Whether preference IO is pending for this profile.
  bool get busy => _shared?.busy ?? _busy;

  /// Serializes preference IO without blocking civil navigation.
  bool _busy = false;

  /// Preference failures are distinct from query failures.
  String? get preferenceError =>
      _shared?.failed == true ? 'Calendar preference unavailable.' : _error;

  /// Last preference-store failure for this selection, cleared on success.
  String? _error;

  /// Current organization restrictions.
  CalendarFilters get filters => preferences != null && !advanced
      ? (project: null, category: null, tag: null)
      : _filters;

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
    final date = ScheduleCalendar.gregorian.dateFromDayNumber(first);
    final days = span.clamp(
      1,
      ScheduleCalendar.gregorian.lastDayNumber - first + 1,
    );
    return MaterializationWindow(
      from: DateTime(date.year, date.month, date.day),
      until: DateTime(date.year, date.month, date.day + days),
      civilFrom: first,
      civilUntil: first + days,
    );
  }

  /// Replace profile-owned state before notifying any query consumer.
  void _selectOwner(String? next) {
    if (_owner == next && _generation != 0) return;
    _owner = next;
    _singleDay = false;
    _span = initialSpan;
    final token = ++_generation;
    _calendar = ScheduleCalendar.gregorian;
    _page = CalendarPage.calendar;
    _filters = (project: null, category: null, tag: null);
    _descending = false;
    _busy = next != null && regional == null;
    _error = null;
    _observedRegional = null;
    today();
    if (regional != null) {
      _regionalChanged();
    } else if (next != null) {
      unawaited(_preferences(next, token));
    }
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
    _day = CivilDate(
      now.year,
      now.month,
      now.day,
    ).dayNumber(ScheduleCalendar.gregorian);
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
  /// Changing only the page preserves a preferred calendar even in a fallback.
  Future<void> display(ScheduleCalendar calendar, CalendarPage page) async {
    final profile = owner;
    if (profile == null || busy) return;
    if (regional != null) {
      final shared = _shared;
      if (shared == null) return;
      if (calendar != preferredCalendar) calendar.dateFromDayNumber(day);
      await shared.setCalendar(calendar, page: page);
      return;
    }
    calendar.dateFromDayNumber(day);
    _busy = true;
    notifyListeners();
    await _preferences(profile, _generation, write: (calendar, page));
  }

  /// Retry failed storage access without persisting a fallback value.
  Future<void> retryPreferences() async {
    final profile = owner;
    if (profile == null || busy) return;
    if (regional != null) {
      await _shared?.retry();
      return;
    }
    _busy = true;
    notifyListeners();
    await _preferences(profile, _generation);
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
        _singleDay = false;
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
    preferences?.removeListener(_modeChanged);
    regional?.removeListener(_regionalChanged);
    _generation++;
    unawaited(_profiles.cancel());
    super.dispose();
  }
}
