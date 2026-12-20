import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';

import '../../../domain/entities/schedule/recurrence_rule.dart';
import '../../../domain/entities/work_target.dart';
import '../../../domain/repositories/task/work_insights_repository.dart';
import '../../activity/occurrence_activity_selection.dart';
import '../../goals/goal_details.dart' show elapsedLabel;
import '../../history/history_filters.dart';
import '../../scheduling/schedule_draft.dart';
import 'dashboard_agenda.dart';

/// Lifetime estimate or explicit allocation, compared with exact closed time.
class WorkEffortPanel extends StatefulWidget {
  /// [editable] enables saves. [civilDay] and [occurrence] select one allocation
  /// instead of lifetime effort. [label] provides the displayed civil date.
  const WorkEffortPanel({
    required this.repository,
    required this.owner,
    required this.target,
    this.editable = true,
    this.civilDay,
    this.occurrence,
    this.label,
    super.key,
  });

  /// Source of committed budget revisions and closed effective intervals.
  final WorkInsightsRepository repository;

  /// Owner captured by the originating route.
  final String owner;

  /// Exact target. Child durations never roll into a parent's comparison.
  final WorkTarget target;

  /// Reports can disclose comparisons without embedding edit actions.
  final bool editable;

  /// Gregorian day ordinal independent of the display calendar.
  final int? civilDay;

  /// Fixed occurrence selection and its transactional guard.
  final OccurrenceActivitySelection? occurrence;

  /// Localized civil-date heading for a day allocation.
  final String? label;

  @override
  State<WorkEffortPanel> createState() => _WorkEffortPanelState();
}

/// Owns the query and protects late dialog saves after navigation changes.
class _WorkEffortPanelState extends State<WorkEffortPanel> {
  /// Reads the exact stable slot when this panel belongs to an occurrence.
  String? get _occurrenceId => widget.occurrence?.occurrence.id;

  /// The originating widget keys the panel by its exact scope.
  late final Stream<WorkEffort> _effort = widget.repository.watchEffort(
    widget.target,
    widget.owner,
    civilDay: widget.civilDay,
    occurrenceId: _occurrenceId,
  );

  /// Unallocated work uses the lifetime budget.
  bool get _lifetime => widget.civilDay == null && widget.occurrence == null;

  /// Localizes a saved amount and keeps a missing value visible as unknown.
  String _amount(BuildContext context, int? minutes) => minutes == null
      ? dashboardText(context, 'Unknown', 'نامشخص')
      : elapsedLabel(Duration(minutes: minutes), context: context);

  /// Displays the two quantities and the actions available to this scope.
  @override
  Widget build(BuildContext context) => StreamBuilder<WorkEffort>(
    stream: _effort,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Text(
          dashboardText(
            context,
            'Effort is unavailable.',
            'اطلاعات تلاش در دسترس نیست.',
          ),
        );
      }
      final reading = snapshot.data;
      if (reading == null) return const LinearProgressIndicator();
      final planned = _amount(context, reading.minutes);
      final actual = elapsedLabel(reading.actual, context: context);
      final scheme = Theme.of(context).colorScheme;
      return Card(
        color: scheme.surface,
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.label ??
                    (_lifetime
                        ? dashboardText(
                            context,
                            'Lifetime effort',
                            'تلاش در کل دوره',
                          )
                        : dashboardText(
                            context,
                            'Occurrence effort',
                            'تلاش رخداد',
                          )),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                _lifetime
                    ? dashboardText(
                        context,
                        'Current lifetime estimate · $planned',
                        'برآورد فعلی کل دوره · $planned',
                      )
                    : dashboardText(
                        context,
                        'Planned effort · $planned',
                        'تلاش برنامه‌ریزی‌شده · $planned',
                      ),
              ),
              Text(
                _lifetime
                    ? dashboardText(
                        context,
                        'Lifetime recorded time · $actual',
                        'زمان ثبت‌شده در کل دوره · $actual',
                      )
                    : dashboardText(
                        context,
                        'Recorded time · $actual',
                        'زمان ثبت‌شده · $actual',
                      ),
              ),
              if (reading.minutes case final minutes?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(
                    value:
                        (reading.actual.inMilliseconds /
                                Duration(minutes: minutes).inMilliseconds)
                            .clamp(0, 1),
                    semanticsLabel: dashboardText(
                      context,
                      'Recorded time relative to estimate',
                      'زمان ثبت‌شده نسبت به برآورد',
                    ),
                  ),
                ),
              Wrap(
                spacing: 8,
                children: [
                  if (widget.editable && (widget.occurrence?.allowNew ?? true))
                    TextButton.icon(
                      onPressed: () => _edit(reading),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(
                        _lifetime
                            ? dashboardText(
                                context,
                                'Edit estimate',
                                'ویرایش برآورد',
                              )
                            : dashboardText(
                                context,
                                'Edit planned minutes',
                                'ویرایش دقیقه‌های برنامه‌ریزی‌شده',
                              ),
                      ),
                    ),
                  if (widget.editable && _lifetime)
                    TextButton.icon(
                      onPressed: _planDay,
                      icon: const Icon(Icons.event_outlined),
                      label: Text(
                        dashboardText(
                          context,
                          'Plan a date',
                          'برنامه‌ریزی برای یک تاریخ',
                        ),
                      ),
                    ),
                  if (DisplayModeScope.watch(context)?.mode ==
                      DisplayMode.advanced)
                    TextButton(
                      onPressed: _history,
                      child: Text(
                        dashboardText(
                          context,
                          'Revision history',
                          'تاریخچهٔ تغییرات',
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  /// Opens a fixed day allocation seeded with today's local civil date.
  Future<void> _planDay() async {
    final jalali =
        RegionalPreferenceScope.watch(context)?.calendar ==
        ScheduleCalendar.jalali;
    final today = DateUtils.dateOnly(DateTime.now());
    final result = await showHistoryRange(
      context,
      current: DateTimeRange(start: today, end: today),
      jalali: jalali,
      singleDay: true,
    );
    if (!mounted || !widget.editable || result == null) return;
    final date = result.start;
    final day = CivilDate(
      date.year,
      date.month,
      date.day,
    ).dayNumber(ScheduleCalendar.gregorian);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          dashboardText(context, 'Planned effort', 'تلاش برنامه‌ریزی‌شده'),
        ),
        content: WorkEffortPanel(
          repository: widget.repository,
          owner: widget.owner,
          target: widget.target,
          civilDay: day,
          label: historyDateLabel(context, date, jalali),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(dashboardText(context, 'Close', 'بستن')),
          ),
        ],
      ),
    );
  }

  /// Shows revisions for this exact lifetime, dated or occurrence budget, with
  /// previous and saved values kept distinct.
  Future<void> _history() async {
    final rows = widget.repository.estimateHistory(
      widget.target,
      widget.owner,
      civilDay: widget.civilDay,
      occurrenceId: _occurrenceId,
    );
    final jalali =
        RegionalPreferenceScope.watch(context)?.calendar ==
        ScheduleCalendar.jalali;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          _lifetime
              ? dashboardText(context, 'Estimate revisions', 'نسخه‌های برآورد')
              : dashboardText(
                  context,
                  'Allocation revisions',
                  'نسخه‌های تخصیص',
                ),
        ),
        content: FutureBuilder<List<EffortRevision>>(
          future: rows,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                dashboardText(
                  context,
                  'History unavailable.',
                  'تاریخچه در دسترس نیست.',
                ),
              );
            }
            final values = snapshot.data;
            if (values == null) return const LinearProgressIndicator();
            if (values.isEmpty) {
              return Text(
                dashboardText(
                  context,
                  'No dated revisions yet.',
                  'هنوز تغییر زمان‌داری ثبت نشده است.',
                ),
              );
            }
            final labels = MaterialLocalizations.of(context);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      dashboardText(
                        context,
                        'Previous ${_amount(context, row.previousMinutes)} · Saved ${_amount(context, row.minutes)}',
                        'قبلی ${_amount(context, row.previousMinutes)} · ذخیره‌شده ${_amount(context, row.minutes)}',
                      ),
                    ),
                    subtitle: Text(
                      '${historyDateLabel(context, row.effectiveAt, jalali)} · '
                      '${labels.formatTimeOfDay(TimeOfDay.fromDateTime(row.effectiveAt.toLocal()))}',
                    ),
                  ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(dashboardText(context, 'Close', 'بستن')),
          ),
        ],
      ),
    );
  }

  /// Saves only against the revision observed at opening. A blank value clears
  /// the explicit budget. The route and occurrence guard remain live to commit.
  Future<void> _edit(WorkEffort expected) async {
    var input = expected.minutes?.toString() ?? '';
    var busy = false;
    String? error;
    final route = ModalRoute.of(context);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (dialog, update) => PopScope(
          canPop: !busy,
          child: AlertDialog(
            scrollable: true,
            title: Text(
              _lifetime
                  ? dashboardText(dialog, 'Estimated effort', 'تلاش برآوردشده')
                  : dashboardText(
                      dialog,
                      'Planned effort',
                      'تلاش برنامه‌ریزی‌شده',
                    ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.label case final label?) Text(label),
                Text(
                  _lifetime
                      ? dashboardText(
                          dialog,
                          'One lifetime budget for this work item.',
                          'یک بودجه برای کل دورهٔ همین کار یا زیرکار.',
                        )
                      : dashboardText(
                          dialog,
                          'This allocation applies only to the selected date or occurrence.',
                          'این تخصیص فقط برای تاریخ یا رخداد انتخاب‌شده است.',
                        ),
                ),
                const SizedBox(height: 8),
                Text(
                  dashboardText(
                    dialog,
                    'Current value · ${_amount(dialog, expected.minutes)}',
                    'مقدار فعلی · ${_amount(dialog, expected.minutes)}',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: input,
                  onChanged: (value) => input = value,
                  enabled: !busy,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: dashboardText(
                      dialog,
                      'Total minutes',
                      'مجموع دقیقه',
                    ),
                    helperText: dashboardText(
                      dialog,
                      'Leave blank to clear',
                      'برای پاک کردن، خالی بگذارید',
                    ),
                    errorText: error,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(dialog),
                child: Text(dashboardText(dialog, 'Close', 'بستن')),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final raw = normalizeScheduleDigits(input.trim());
                        final value = int.tryParse(raw);
                        if (raw.isNotEmpty &&
                            (value == null || value < 1 || value > 525600)) {
                          update(
                            () => error = dashboardText(
                              dialog,
                              'Enter 1–525600 minutes.',
                              'از ۱ تا ۵۲۵۶۰۰ دقیقه وارد کنید.',
                            ),
                          );
                          return;
                        }
                        update(() {
                          busy = true;
                          error = null;
                        });
                        final occurrence = widget.occurrence;
                        // Use the same guarded save for a dated allocation or a slot.
                        final repository = widget.repository;
                        save() => repository.setEstimate(
                          widget.target,
                          owner: widget.owner,
                          expected: expected.minutes,
                          expectedRevision: expected.revision,
                          minutes: value,
                          civilDay: widget.civilDay,
                          occurrenceId: _occurrenceId,
                          current: () =>
                              mounted &&
                              widget.editable &&
                              dialog.mounted &&
                              route?.isActive != false,
                        );
                        final result = await (occurrence == null
                            ? save()
                            : occurrence.commit(save));
                        if (!dialog.mounted) return;
                        result.fold(
                          (_) => update(() {
                            busy = false;
                            error = dashboardText(
                              dialog,
                              'Unable to save. Reopen to review the current estimate.',
                              'ذخیره ممکن نبود. برای دیدن برآورد فعلی دوباره باز کنید.',
                            );
                          }),
                          (_) => Navigator.pop(dialog),
                        );
                      },
                child: Text(dashboardText(dialog, 'Save', 'ذخیره')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
