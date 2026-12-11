// Shows original segments, effective intervals and every correction. Displays overlap
// warnings without choosing an aggregate overlap total.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

import '../time_history_cubit.dart';
import '../time_entry_editor.dart';
import '../../tasks/bloc/timer_cubit.dart';
import '../../tasks/views/timer_controls.dart';
import '../../activity/occurrence_activity_label.dart';
import '../../activity/occurrence_activity_picker.dart';

/// Shows original segments, effective intervals and every correction. Displays overlap
/// warnings without choosing an aggregate overlap total.
class HistoryView extends StatelessWidget {
  /// Creates HistoryView from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [createCubit]: Factory for a view-owned workflow disposed by its provider.
  /// [loadTargets]: Loader of display choices; writes revalidate owner integrity.
  /// [embedded]: Whether the view is inside the tab shell rather than a pushed route.
  const HistoryView({
    super.key,
    required this.createCubit,
    required this.loadTargets,
    this.embedded = false,
    this.timer,
    this.openOccurrence,
    this.readReference,
  });

  /// Factory for a view-owned workflow disposed by its provider.
  final TimeHistoryCubit Function() createCubit;

  /// Loader of display choices; writes revalidate owner integrity.
  final Future<List<TimeTargetOption>> Function() loadTargets;

  /// Whether the view is inside the tab shell rather than a pushed route.
  final bool embedded;

  /// Shared timer workflow; the history view does not own its disposal.
  final TimerCubit? timer;

  /// Shared explicit picker for target-specific or global history.
  final OpenOccurrenceActivity? openOccurrence;

  /// Resolves historical labels for exact saved associations.
  final OccurrenceReferenceReader? readReference;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit(),
    child: _HistoryContent(
      loadTargets: loadTargets,
      embedded: embedded,
      timer: timer,
      openOccurrence: openOccurrence,
      readReference: readReference,
    ),
  );
}

/// Internal history content view lifecycle/draft state; resources are released on
/// disposal.
class _HistoryContent extends StatefulWidget {
  /// Creates _HistoryContent from its explicit dependencies and values.
  ///
  /// [loadTargets]: Loader of display choices; writes revalidate owner integrity.
  /// [embedded]: Whether the view is inside the tab shell rather than a pushed route.
  const _HistoryContent({
    required this.loadTargets,
    required this.embedded,
    this.timer,
    this.openOccurrence,
    this.readReference,
  });

  /// Loader of display choices; writes revalidate owner integrity.
  final Future<List<TimeTargetOption>> Function() loadTargets;

  /// Whether the view is inside the tab shell rather than a pushed route.
  final bool embedded;

  /// Application-owned timer shown for this history target, if provided.
  final TimerCubit? timer;

  /// Opens the picker without changing the existing history association.
  final OpenOccurrenceActivity? openOccurrence;

  /// Read-only label source for already persisted occurrences.
  final OccurrenceReferenceReader? readReference;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<_HistoryContent> createState() => _HistoryContentState();
}

/// Internal history content state view lifecycle/draft state; resources are released on
/// disposal.
class _HistoryContentState extends State<_HistoryContent> {
  /// Prevents opening concurrent editor dialogs while options load.
  bool _opening = false;

  /// Applies a draft transformation while editable, or opens the component draft dialog;
  /// persistence is deferred to save.
  Future<void> _edit([TimeHistoryEntry? entry]) async {
    if (_opening) return;
    final cubit = context.read<TimeHistoryCubit>();
    setState(() => _opening = true);
    try {
      final options = entry == null && cubit.target == null
          ? await widget.loadTargets()
          : <TimeTargetOption>[];
      if (!mounted || cubit.isClosed) return;
      final selection = cubit.selection;
      if (selection?.current == false) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialog) {
          final editor = BlocProvider.value(
            value: cubit,
            child: TimeEntryEditor(
              options: options,
              fixedTarget: cubit.target,
              correcting: entry,
            ),
          );
          if (selection == null) return editor;
          return ListenableBuilder(
            listenable: selection,
            builder: (_, child) => selection.current
                ? child!
                : AlertDialog(
                    content: const Text('Profile changed. Close this editor.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
            child: editor,
          );
        },
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load time-entry options. Please retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.embedded
        ? const MainTabAppBar(title: 'Time history')
        : AppBar(title: const Text('Time history')),
    body: BlocBuilder<TimeHistoryCubit, TimeHistoryState>(
      builder: (context, state) {
        final result = state.lastResult;
        final selection = context.read<TimeHistoryCubit>().selection;
        return Column(
          children: [
            if (selection != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text('Selected occurrence: ${selection.label}'),
              ),
            if (widget.timer != null)
              TimerOverview(
                timer: widget.timer!,
                target: context.read<TimeHistoryCubit>().target,
                occurrenceId: selection?.occurrence.id,
                canAct: selection == null ? null : () => selection.current,
                readReference: widget.readReference,
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed:
                          state.loading ||
                              state.saving ||
                              _opening ||
                              selection?.allowNew == false
                          ? null
                          : () => _edit(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add manual entry'),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh history',
                    onPressed: state.saving
                        ? null
                        : context.read<TimeHistoryCubit>().load,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            if (selection == null && widget.openOccurrence != null)
              TextButton.icon(
                key: const ValueKey('history-select-occurrence'),
                onPressed: state.saving || _opening
                    ? null
                    : () => widget.openOccurrence!(
                        context,
                        context.read<TimeHistoryCubit>().target,
                      ),
                icon: const Icon(Icons.event_available),
                label: const Text('Select occurrence activity'),
              ),
            if (result != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  result.overlappingSegmentIds.isEmpty
                      ? 'Time saved.'
                      : 'Saved with overlaps: ${result.overlappingSegmentIds.length} other record(s). Overlapping intervals were retained.',
                  key: const ValueKey('time-save-result'),
                ),
              ),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  state.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Durations are shown per record. Overlapping records are not combined into a total here.',
              ),
            ),
            Expanded(
              child: state.loading
                  ? const Center(child: CircularProgressIndicator())
                  : state.entries.isEmpty
                  ? const Center(child: Text('No time records yet.'))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 120),
                      children: [
                        for (final entry in state.entries)
                          Card(
                            child: ExpansionTile(
                              key: ValueKey('time-record-${entry.original.id}'),
                              title: Text(entry.targetLabel),
                              subtitle: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${entry.source.name} | ${entry.duration == null ? "Running" : "${entry.duration!.inSeconds} seconds"}\n${_instant(entry.startsAt)}',
                                  ),
                                  if (entry.occurrenceId case final id?)
                                    if (selection != null)
                                      Text('Occurrence: ${selection.label}')
                                    else if (entry.target != null)
                                      OccurrenceActivityLabel(
                                        target: entry.target!,
                                        occurrenceId: id,
                                        readReference: widget.readReference,
                                      ),
                                ],
                              ),
                              childrenPadding: const EdgeInsets.all(12),
                              expandedCrossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Effective: ${_instant(entry.startsAt)} to ${entry.endsAt == null ? "Running" : _instant(entry.endsAt!)}',
                                ),
                                Text(
                                  entry.occurrenceId != null
                                      ? 'Association: selected occurrence (retained)'
                                      : entry.target == null
                                      ? 'Standalone entry'
                                      : 'Task only',
                                ),
                                Text(
                                  'Original: ${entry.original.startsAt.toIso8601String()} to ${entry.original.endsAt?.toIso8601String() ?? "Open"}',
                                ),
                                for (final correction in entry.corrections)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      'Correction ${correction.revision}: ${correction.startsAt.toIso8601String()} to ${correction.endsAt.toIso8601String()}\n'
                                      '${correction.reason}\nRecorded ${correction.createdAt.toIso8601String()}',
                                    ),
                                  ),
                                if (!entry.canCorrect)
                                  const Text(
                                    'Stop this session before correcting its history.',
                                  ),
                                TextButton.icon(
                                  onPressed:
                                      !entry.canCorrect ||
                                          state.saving ||
                                          _opening
                                      ? null
                                      : () => _edit(entry),
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Correct record'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    ),
  );

  /// Formats the stored instant in the device zone with localized date/time text and an
  /// explicit UTC offset.
  String _instant(DateTime instant) {
    final value = instant.toLocal();
    final locale = MaterialLocalizations.of(context);
    return '${locale.formatMediumDate(value)} ${locale.formatTimeOfDay(TimeOfDay.fromDateTime(value), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))} ${offsetLabel(value)}';
  }
}
