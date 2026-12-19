import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/work_target.dart';
import '../../../domain/repositories/task/work_insights_repository.dart';
import '../../scheduling/schedule_draft.dart';
import 'dashboard_agenda.dart';
import 'timer_controls.dart';

/// Lifetime estimate and exact-target actual effort for a saved task/subtask.
class WorkEffortPanel extends StatefulWidget {
  /// [editable] exposes the optional estimate editor on the selected work.
  const WorkEffortPanel({
    required this.repository,
    required this.owner,
    required this.target,
    this.editable = true,
    super.key,
  });

  /// Source of the committed estimate and closed effective intervals.
  final WorkInsightsRepository repository;

  /// Owner captured by the originating work route.
  final String owner;

  /// Exact target. Child durations never roll into a parent's comparison.
  final WorkTarget target;

  /// Reports can disclose the same comparison without embedding an editor.
  final bool editable;

  /// Retains one observation per work identity.
  @override
  State<WorkEffortPanel> createState() => _WorkEffortPanelState();
}

/// Owns the query and protects late dialog saves when the card changes identity.
class _WorkEffortPanelState extends State<WorkEffortPanel> {
  /// The originating widget keys the panel by target identity.
  late final Stream<WorkEffort> _effort = widget.repository.watchEffort(
    widget.target,
    widget.owner,
  );

  /// Labels the current budget and effective lifetime actual independently.
  @override
  Widget build(BuildContext context) => StreamBuilder<WorkEffort>(
    stream: _effort,
    builder: (context, snapshot) {
      final reading = snapshot.data;
      if (snapshot.hasError) {
        return Text(
          dashboardText(
            context,
            'Effort is unavailable.',
            'اطلاعات تلاش در دسترس نیست.',
          ),
        );
      }
      if (reading == null) return const LinearProgressIndicator();
      final minutes = reading.minutes;
      final actual = formatTimerDuration(reading.actual);
      final planned = minutes == null
          ? dashboardText(context, 'Unknown', 'نامشخص')
          : formatTimerDuration(Duration(minutes: minutes));
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dashboardText(context, 'Lifetime effort', 'تلاش در کل دوره'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(
              dashboardText(
                context,
                'Current lifetime estimate · $planned',
                'برآورد فعلی کل دوره · $planned',
              ),
            ),
            Text(
              dashboardText(
                context,
                'Lifetime recorded time · $actual',
                'زمان ثبت‌شده در کل دوره · $actual',
              ),
            ),
            if (minutes != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(
                  value:
                      (reading.actual.inMilliseconds /
                              Duration(minutes: minutes).inMilliseconds)
                          .clamp(0, 1)
                          .toDouble(),
                  semanticsLabel: dashboardText(
                    context,
                    'Recorded time relative to estimate',
                    'زمان ثبت‌شده نسبت به برآورد',
                  ),
                ),
              ),
            if (widget.editable)
              TextButton.icon(
                onPressed: () => _edit(minutes),
                icon: const Icon(Icons.edit_outlined),
                label: Text(
                  dashboardText(context, 'Edit estimate', 'ویرایش برآورد'),
                ),
              ),
          ],
        ),
      );
    },
  );

  /// Saves only against the estimate observed at open. Blank clears the
  /// estimate. The same normalizer accepts Persian and Arabic-Indic input.
  Future<void> _edit(int? expected) async {
    var input = expected?.toString() ?? '';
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
              dashboardText(dialog, 'Estimated effort', 'تلاش برآوردشده'),
            ),
            content: TextFormField(
              initialValue: input,
              onChanged: (value) => input = value,
              enabled: !busy,
              keyboardType: TextInputType.number,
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
                        final result = await widget.repository.setEstimate(
                          widget.target,
                          owner: widget.owner,
                          expected: expected,
                          minutes: value,
                          current: () =>
                              mounted &&
                              dialog.mounted &&
                              route?.isActive != false,
                        );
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
