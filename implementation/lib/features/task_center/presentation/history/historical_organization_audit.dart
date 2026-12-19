import 'package:material_ui/material_ui.dart';

import '../../domain/entities/time_organization_attribution.dart';
import '../../domain/entities/time_session.dart';
import '../../domain/repositories/task/work_insights_repository.dart';
import '../tasks/views/dashboard_agenda.dart';

/// Displays captured organization using the application's current language.
String historicalOrganizationLabel(
  BuildContext context,
  TimeOrganizationAttribution? value,
) {
  if (value == null) {
    return dashboardText(
      context,
      'Historical organization unknown',
      'سازمان‌دهی تاریخی نامشخص',
    );
  }
  final parts = [
    if (value.project case final project?)
      '${dashboardText(context, 'Project', 'پروژه')} · ${project.title}',
    if (value.category case final category?)
      '${dashboardText(context, 'Category', 'دسته')} · ${category.title}',
    for (final tag in value.tags) '#${tag.title}',
  ];
  return parts.isEmpty
      ? dashboardText(
          context,
          'No organization assigned',
          'سازمان‌دهی تعیین نشده',
        )
      : parts.join('  /  ');
}

/// Retains the original and every user-authorized organization correction.
class HistoricalOrganizationAudit extends StatelessWidget {
  /// [owner] and [current] authorize reassociation only from the active history.
  const HistoricalOrganizationAudit({
    required this.entry,
    required this.owner,
    required this.current,
    this.repository,
    super.key,
  });

  /// The original historical time interval and its organization revisions.
  final TimeHistoryEntry entry;

  /// Optional service, installed on production history routes.
  final WorkInsightsRepository? repository;

  /// The owner captured when opening the history query.
  final String? owner;

  /// Whether this route can still write to its captured scope.
  final bool Function() current;

  /// Displays the original unknown state even when a correction later exists.
  @override
  Widget build(BuildContext context) {
    final history = entry.organizationHistory;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dashboardText(
              context,
              'Historical organization',
              'سازمان‌دهی تاریخی',
            ),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Text(
            historicalOrganizationLabel(
              context,
              history.firstOrNull?.revision == 0 ? history.first : null,
            ),
          ),
          for (final snapshot in history.where((value) => value.revision > 0))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '${dashboardText(context, 'Correction', 'اصلاح')} ${snapshot.revision} · ${historicalOrganizationLabel(context, snapshot)}\n'
                '${snapshot.reason} · ${snapshot.capturedAt.toIso8601String()}',
              ),
            ),
          if (repository != null && owner != null && entry.canCorrect)
            TextButton.icon(
              onPressed: () => _reassociate(context),
              icon: const Icon(Icons.drive_file_move_outline),
              label: Text(
                dashboardText(
                  context,
                  'Correct organization',
                  'اصلاح سازمان‌دهی',
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The form records an explicit reason and retains the reviewed revision.
  Future<void> _reassociate(BuildContext context) async {
    if (!current()) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _OrganizationCorrectionDialog(
        entry: entry,
        owner: owner!,
        repository: repository!,
        current: current,
      ),
    );
  }
}

/// Owns the correction reason and prevents duplicate writes during commit.
class _OrganizationCorrectionDialog extends StatefulWidget {
  /// Pins the original entry, owner and navigation guard.
  const _OrganizationCorrectionDialog({
    required this.entry,
    required this.owner,
    required this.repository,
    required this.current,
  });

  /// Exact reviewed historic segment and revision.
  final TimeHistoryEntry entry;

  /// Originating profile.
  final String owner;

  /// Append-only correction authority.
  final WorkInsightsRepository repository;

  /// Route scope, checked again inside the transaction.
  final bool Function() current;

  /// Creates state for the reason input and write.
  @override
  State<_OrganizationCorrectionDialog> createState() =>
      _OrganizationCorrectionState();
}

/// Handles the field lifecycle and reports a stale or unsuccessful save.
class _OrganizationCorrectionState
    extends State<_OrganizationCorrectionDialog> {
  /// User-entered rationale, disposed with the dialog.
  final _reason = TextEditingController();

  /// Prevents concurrent writes or dismissal before the result.
  bool _busy = false;

  /// Localized, retryable write or input failure.
  String? _error;

  /// Releases the text controller after the dialog is removed.
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  /// Appends a correction for the exact revision the history showed.
  Future<void> _save() async {
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(
        () => _error = dashboardText(
          context,
          'Enter a reason.',
          'دلیل را وارد کنید.',
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.repository.reassociateTime(
      widget.entry.original.id,
      owner: widget.owner,
      reason: reason,
      expectedRevision: widget.entry.organization?.revision ?? 0,
      current: () => mounted && widget.current(),
    );
    if (!mounted) return;
    result.fold(
      (_) => setState(() {
        _busy = false;
        _error = dashboardText(
          context,
          'Unable to save. Reopen this record to review its current organization.',
          'ذخیره ممکن نبود. برای بررسی سازمان‌دهی فعلی این رکورد را دوباره باز کنید.',
        );
      }),
      (_) => Navigator.of(context).pop(),
    );
  }

  /// Explains which values are copied and that the original stays available.
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      scrollable: true,
      title: Text(
        dashboardText(
          context,
          'Apply current organization?',
          'سازمان‌دهی فعلی اعمال شود؟',
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dashboardText(
              context,
              'Use the work’s current project, category and tags for this time entry. The original and reason remain in the history.',
              'پروژه، دسته و برچسب‌های فعلی کار برای این ثبت زمان استفاده می‌شوند. مقدار اصلی و دلیل در تاریخچه می‌مانند.',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reason,
            enabled: !_busy,
            maxLength: 500,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: dashboardText(context, 'Reason', 'دلیل'),
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(dashboardText(context, 'Close', 'بستن')),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(
            dashboardText(context, 'Apply correction', 'اعمال اصلاح'),
          ),
        ),
      ],
    ),
  );
}
