import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/navigation/workspace_navigator.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import '../../../domain/entities/schedule/materialization_window.dart';
import '../../../domain/entities/schedule/recurrence_rule.dart';
import '../../../domain/entities/schedule/schedule_definition.dart';
import '../../../domain/repositories/schedule_repository.dart';
import '../../../domain/usecases/schedule/schedule_edits.dart';
import '../../scheduling/occurrence_editor.dart';
import '../../scheduling/schedule_text.dart';
import '../../../domain/entities/work_target.dart';
import '../calendar_navigation.dart';

/// Selected-day recovery route. It observes one bounded committed page and
/// never participates in normal agenda membership or recurrence expansion.
final class SkippedOccurrencesView extends StatefulWidget {
  /// Captures the calendar's owner, civil day, display label and effective
  /// organization filters. [clock] is the same clock used by edit commands.
  const SkippedOccurrencesView({
    super.key,
    required this.repository,
    required this.edits,
    required this.identity,
    required this.ownerId,
    required this.day,
    required this.calendar,
    required this.dateLabel,
    required this.filters,
    required this.clock,
  });

  /// Existing persistence read boundary.
  final ScheduleRepository repository;

  /// Existing single-occurrence mutation workflow, used only by child editors.
  final ScheduleEdits edits;

  /// Current local selection and its committed changes.
  final CurrentUserProvider identity;

  /// Pinned owner; the route cannot be reused by another profile.
  final String ownerId;

  /// Selected civil ordinal, independent of display calendar.
  final int day;

  /// Calendar used for civil placement labels, not recurrence calculation.
  final ScheduleCalendar calendar;

  /// Display label captured for the selected day.
  final String dateLabel;

  /// Effective organization scope (unfiltered in Simple mode).
  final CalendarFilters filters;

  /// Shared edit clock passed unchanged to the editor.
  final DateTime Function() clock;

  /// Creates the page and subscription owner.
  @override
  State<SkippedOccurrencesView> createState() => _SkippedOccurrencesViewState();
}

/// Owns only the recovery read subscription, cursor and navigation latch.
/// Each page replaces the previous one; no unbounded accumulated list is held.
final class _SkippedOccurrencesViewState extends State<SkippedOccurrencesView> {
  /// Freeze route inputs for its lifetime rather than rebasing a pending read.
  late final SkippedOccurrencesView _route;

  /// Cancels old-page emissions independently of the profile subscription.
  StreamSubscription<SkippedOccurrencePage>? _pages;

  /// Revokes on profile selection changes, including away-and-back transitions.
  late final StreamSubscription<Object?> _profiles;

  /// Recaptures local day boundaries after background/device-zone changes.
  late final AppLifecycleListener _lifecycle;

  /// Rejects emissions and callbacks belonging to an older page request.
  int _generation = 0;

  /// Once revoked, this route cannot become authoritative again.
  bool _revoked = false;

  /// Latest committed page, null during loading or failure.
  SkippedOccurrencePage? _page;

  /// Exclusive page-start cursor; null means the first page.
  String? _after;

  /// Sanitized read failure; never displays SQL or private diagnostics.
  String? _error;

  /// Prevents concurrent pushes even before the next rebuild.
  bool _editorOpen = false;

  /// Live selection is checked again for every navigation action.
  bool get _owned =>
      !_revoked &&
      _route.ownerId.isNotEmpty &&
      _route.identity.userId == _route.ownerId;

  /// Start one owned query without touching the calendar materializer.
  @override
  void initState() {
    super.initState();
    _route = widget;
    _revoked = !_owned;
    _profiles = _route.identity.userChanges.listen(
      (user) {
        if (user?.id != _route.ownerId) _revoke();
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
    _lifecycle = AppLifecycleListener(onResume: () => _load());
    if (_owned) _load();
  }

  /// A replaced route configuration must not inherit another scope's results.
  @override
  void didUpdateWidget(covariant SkippedOccurrencesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ownerId != _route.ownerId ||
        widget.day != _route.day ||
        widget.filters != _route.filters ||
        widget.calendar != _route.calendar ||
        !identical(widget.identity, _route.identity) ||
        !identical(widget.repository, _route.repository) ||
        !identical(widget.edits, _route.edits)) {
      _revoke();
    }
  }

  /// Remove old-owner data immediately and invalidate any already queued events.
  void _revoke() {
    if (!mounted || _revoked) return;
    setState(() {
      _revoked = true;
      _generation++;
      _page = null;
      _error = null;
    });
    unawaited(_pages?.cancel());
    _pages = null;
  }

  /// Build independent local midnights; do not assume a day is 24 hours.
  MaterializationWindow _window() {
    final date = ScheduleCalendar.gregorian.dateFromDayNumber(_route.day);
    return MaterializationWindow(
      from: DateTime(date.year, date.month, date.day),
      until: DateTime(date.year, date.month, date.day + 1),
      civilFrom: _route.day,
      civilUntil: _route.day + 1,
    );
  }

  /// A late result must belong to this mounted owner and current generation.
  bool _current(int generation) =>
      mounted && _owned && generation == _generation;

  /// Replaces the query rather than appending rows. Restarting from the first
  /// page also handles inserts before the previous cursor and restores outside
  /// this selected day. The watcher refreshes after committed table changes.
  void _load({String? after}) {
    if (!mounted || !_owned) return;
    final generation = ++_generation;
    unawaited(_pages?.cancel());
    _pages = null;
    setState(() {
      _after = after;
      _page = null;
      _error = null;
    });
    try {
      final filters = _route.filters;
      _pages = _route.repository
          .watchSkippedPlacements(
            ownerId: _route.ownerId,
            window: _window(),
            afterId: after,
            projectId: filters.project,
            categoryId: filters.category,
            tagId: filters.tag,
          )
          .listen(
            (page) {
              if (!_current(generation)) return;
              // Reject mismatched metadata rather than displaying a partial or
              // cross-owner result if a future adapter violates its read contract.
              if (page.entries.length > SkippedOccurrencePage.maxPageSize ||
                  page.entries.any(
                    (entry) =>
                        entry.schedule.ownerId != _route.ownerId ||
                        entry.schedule.id != entry.occurrence.scheduleId ||
                        entry.occurrence.original == null,
                  )) {
                _fail(generation);
                return;
              }
              setState(() {
                _page = page;
                _error = null;
              });
            },
            onError: (Object _) => _fail(generation),
            onDone: () => _fail(generation),
          );
    } catch (_) {
      _fail(generation);
    }
  }

  /// Distinguish an unavailable page from a successful empty result.
  void _fail(int generation) {
    if (!_current(generation)) return;
    setState(() {
      _page = null;
      _error = 'Skipped occurrences unavailable. Retry the selected day.';
    });
  }

  /// Opens only a row from the exact live page. The editor must observe the
  /// skip afresh and can never switch to general edit mode from this route.
  Future<void> _open(
    SkippedOccurrencePage page,
    SkippedOccurrenceEntry entry,
  ) async {
    if (!mounted ||
        !_owned ||
        _editorOpen ||
        !identical(_page, page) ||
        entry.schedule.ownerId != _route.ownerId ||
        entry.schedule.id != entry.occurrence.scheduleId) {
      return;
    }
    _editorOpen = true;
    try {
      // Keep restoration inside the workspace rather than the installation
      // shell so the detail route retains regional and reminder scopes.
      await workspaceNavigator(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (routeContext) {
            // The recovery listener is already mounted and records even a
            // profile change followed by a return before this route builds.
            if (!mounted || !_owned) {
              // This route can outlive recovery, so its locale lookup must
              // use the new route's context even after the parent is disposed.
              return Scaffold(
                appBar: AppBar(
                  title: Text(ScheduleText.details.of(routeContext)),
                ),
                body: Center(
                  child: Text(
                    scheduleCopy(
                      routeContext,
                      'Profile changed. Close this editor.',
                      'نمایه تغییر کرد. ویرایشگر را ببندید.',
                    ),
                  ),
                ),
              );
            }
            return OccurrenceEditor(
              edits: _route.edits,
              schedule: entry.schedule,
              occurrenceId: entry.occurrence.id,
              title: entry.title,
              identity: _route.identity,
              clock: _route.clock,
              restoreOnly: true,
              displayCalendar: _route.calendar,
            );
          },
        ),
      );
    } finally {
      _editorOpen = false;
      // A pop result is not proof of mutation. Re-read committed membership
      // even after system Back, and avoid leaving an empty later page stranded.
      if (mounted && _owned) _load();
    }
  }

  /// Revoke queued emissions before releasing subscriptions and lifecycle hooks.
  @override
  void dispose() {
    _generation++;
    _revoked = true;
    _lifecycle.dispose();
    unawaited(_pages?.cancel());
    unawaited(_profiles.cancel());
    super.dispose();
  }

  /// Formats actual stored placement, never a predicted restore destination.
  String _placement(BuildContext context, ScheduleOccurrence row) =>
      schedulePlacementLabel(context, row, _route.calendar);

  /// A narrow or scaled viewport keeps controls in a single scrollable column.
  /// Protected rows remain inspectable; the editor/repository decides whether
  /// restoration is available. The list never promises that restore succeeds.
  @override
  Widget build(BuildContext context) {
    final page = _page;
    final owned = _owned;
    return Scaffold(
      appBar: AppBar(title: Text(ScheduleText.skipped.of(context))),
      body: SafeArea(
        child: !owned
            ? Center(
                child: Text(
                  scheduleCopy(
                    context,
                    'Profile changed. Close recovery and reopen it.',
                    'نمایه تغییر کرد. صفحهٔ بازیابی را ببندید و دوباره باز کنید.',
                  ),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: ZamaanDesign.editorWidth,
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(ZamaanDesign.space),
                    children: [
                      EditorSection(
                        title: _route.dateLabel,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              scheduleCopy(
                                context,
                                'Last stored placements on the selected day. Restoration returns to the original schedule, which may be on another day.',
                                'آخرین زمان‌بندی ثبت‌شده در روز انتخابی. رخداد پس از بازگردانی ممکن است طبق برنامهٔ اصلی در روز دیگری قرار بگیرد.',
                              ),
                            ),
                            if (_route.filters !=
                                (project: null, category: null, tag: null))
                              Text(
                                scheduleCopy(
                                  context,
                                  'Calendar organization filters applied.',
                                  'فیلترهای دسته‌بندی تقویم اعمال شده‌اند.',
                                ),
                              ),
                            Text(
                              scheduleCopy(
                                context,
                                'Skipped records are excluded from normal calendar counts. Reopen recovery after changing calendar filters or display mode.',
                                'رخدادهای ردشده در شمار عادی تقویم نمی‌آیند. پس از تغییر فیلترها یا حالت نمایش، این صفحه را دوباره باز کنید.',
                              ),
                            ),
                            if (_error case final error?) ...[
                              Text(
                                scheduleCopy(
                                  context,
                                  error,
                                  'بارگیری رخدادهای ردشده ممکن نیست. دوباره تلاش کنید.',
                                ),
                              ),
                              TextButton(
                                onPressed: () => _load(after: _after),
                                child: Text(
                                  scheduleCopy(
                                    context,
                                    'Retry skipped occurrences',
                                    'تلاش دوباره',
                                  ),
                                ),
                              ),
                            ] else if (page == null)
                              LinearProgressIndicator(
                                semanticsLabel: scheduleCopy(
                                  context,
                                  'Loading skipped occurrences',
                                  'در حال بارگیری رخدادهای ردشده',
                                ),
                              )
                            else if (page.entries.isEmpty)
                              Text(
                                scheduleCopy(
                                  context,
                                  'No skipped occurrences on this page',
                                  'در این صفحه رخداد ردشده‌ای وجود ندارد',
                                ),
                              )
                            else
                              Text(
                                scheduleCopy(
                                  context,
                                  '${page.entries.length} shown',
                                  '${page.entries.length} رخداد در این صفحه',
                                ),
                              ),
                            Wrap(
                              children: [
                                if (_after != null)
                                  TextButton(
                                    onPressed: () => _load(),
                                    child: Text(
                                      scheduleCopy(
                                        context,
                                        'First page',
                                        'صفحهٔ اول',
                                      ),
                                    ),
                                  ),
                                if (page?.nextAfterId case final cursor?)
                                  TextButton(
                                    onPressed: () {
                                      if (_owned && identical(_page, page)) {
                                        _load(after: cursor);
                                      }
                                    },
                                    child: Text(
                                      scheduleCopy(
                                        context,
                                        'Next page',
                                        'صفحهٔ بعد',
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (page != null)
                        for (final entry in page.entries)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: EditorSection(
                              title: entry.title,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    entry.schedule.target.kind ==
                                            WorkTargetKind.task
                                        ? scheduleCopy(
                                            context,
                                            'Task · Skipped',
                                            'کار · ردشده',
                                          )
                                        : scheduleCopy(
                                            context,
                                            'Subtask · Skipped',
                                            'زیرکار · ردشده',
                                          ),
                                  ),
                                  Text(_placement(context, entry.occurrence)),
                                  if (entry.occurrence.protected)
                                    Text(
                                      scheduleCopy(
                                        context,
                                        'Protected · Read-only',
                                        'محافظت‌شده · فقط خواندنی',
                                      ),
                                    ),
                                  OutlinedButton(
                                    key: ValueKey(
                                      'skipped-${entry.occurrence.id}',
                                    ),
                                    onPressed: () =>
                                        unawaited(_open(page, entry)),
                                    child: Text(
                                      scheduleCopy(
                                        context,
                                        'View skipped occurrence',
                                        'مشاهدهٔ رخداد ردشده',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
