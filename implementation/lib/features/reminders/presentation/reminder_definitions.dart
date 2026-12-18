import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import '../../task_center/domain/entities/schedule/recurrence_rule.dart';
import '../../task_center/domain/services/schedule_temporal_resolver.dart';
import '../domain/reminder_intent.dart';
import 'reminder_scope.dart';
import 'reminder_text.dart';

/// Edits a complete list without persisting it. The parent owns the draft and
/// decides when to commit it alongside the relevant schedule or occurrence.
final class ReminderDefinitions extends StatelessWidget {
  /// [shape] is the current effective or drafted schedule timing. [onChanged]
  /// receives complete validated values and is null when the editor is locked.
  const ReminderDefinitions({
    super.key,
    required this.shape,
    required this.definitions,
    required this.resolver,
    this.onChanged,
  });

  /// Determines the trigger types available in the definition form.
  final ScheduleShape shape;

  /// Values retained even if a subsequent shape change makes them incompatible.
  final List<ReminderDefinition> definitions;

  /// Shared offline named-zone authority.
  final ScheduleTemporalResolver resolver;

  /// Receives a complete replacement after a local draft change.
  final ValueChanged<List<ReminderDefinition>>? onChanged;

  /// Opens a locally validated form. Rechecks the baseline after the route
  /// returns so a retained dialog cannot overwrite a refreshed list.
  Future<void> _edit(BuildContext context, int? index) async {
    final identity = ReminderScope.maybeOf(context)?.identity;
    final owner = identity?.userId;
    final result = await showDialog<ReminderDefinition>(
      context: context,
      builder: (_) => _DefinitionDialog(
        shape: shape,
        original: index == null ? null : definitions[index],
        others: [
          for (var i = 0; i < definitions.length; i++)
            if (i != index) definitions[i],
        ],
        resolver: resolver,
        identity: identity,
        owner: owner,
      ),
    );
    if (!context.mounted || result == null) return;
    final current = (context as Element).widget as ReminderDefinitions;
    if (current.shape != shape ||
        !identical(current.definitions, definitions)) {
      return;
    }
    current.onChanged?.call([
      for (var i = 0; i < definitions.length; i++)
        i == index ? result : definitions[i],
      if (index == null) result,
    ]);
  }

  /// Renders draft summaries and controls in both display modes. The icon
  /// actions reserve 48 logical pixels even with compact visual density.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (definitions.isEmpty) Text(ReminderText.empty.of(context)),
      for (var i = 0; i < definitions.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(describeReminder(context, definitions[i]))),
              if (onChanged != null) ...[
                IconButton(
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(48),
                  ),
                  tooltip: ReminderText.edit.of(context),
                  onPressed: () => _edit(context, i),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(48),
                  ),
                  tooltip: ReminderText.remove.of(context),
                  onPressed: () {
                    final current =
                        (context as Element).widget as ReminderDefinitions;
                    if (identical(current.definitions, definitions)) {
                      current.onChanged?.call([
                        for (var j = 0; j < definitions.length; j++)
                          if (j != i) definitions[j],
                      ]);
                    }
                  },
                  icon: const Icon(Icons.close),
                ),
              ],
            ],
          ),
        ),
      if (onChanged != null && !remindersFitShape(definitions, shape))
        Text(
          ReminderText.incompatible.of(context),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      if (onChanged != null && shape != ScheduleShape.legacy)
        OutlinedButton.icon(
          onPressed: () => _edit(context, null),
          icon: const Icon(Icons.add),
          label: Text(ReminderText.add.of(context)),
        ),
    ],
  );
}

/// Maps the supported shape/trigger combinations using domain validation.
List<ReminderTrigger> _allowed(ScheduleShape shape) => [
  for (final (trigger, sample) in [
    (ReminderTrigger.atStart, ReminderDefinition(ReminderTrigger.atStart)),
    (
      ReminderTrigger.beforeStart,
      ReminderDefinition(ReminderTrigger.beforeStart, minutes: 1),
    ),
    (ReminderTrigger.atEnd, ReminderDefinition(ReminderTrigger.atEnd)),
    (
      ReminderTrigger.beforeEnd,
      ReminderDefinition(ReminderTrigger.beforeEnd, minutes: 1),
    ),
    (
      ReminderTrigger.civilTime,
      ReminderDefinition(ReminderTrigger.civilTime, zone: 'UTC'),
    ),
  ])
    if (remindersFitShape([sample], shape)) trigger,
];

/// Checks compatibility with domain shape rules without discarding any input.
bool remindersFitShape(
  List<ReminderDefinition> definitions,
  ScheduleShape shape,
) {
  try {
    for (final definition in definitions) {
      definition.validateShape(shape);
    }
    return true;
  } on ArgumentError {
    return false;
  }
}

/// Selects the localized name of one portable trigger.
ReminderText _triggerText(ReminderTrigger trigger) => switch (trigger) {
  ReminderTrigger.atStart => ReminderText.atStart,
  ReminderTrigger.beforeStart => ReminderText.beforeStart,
  ReminderTrigger.atEnd => ReminderText.atEnd,
  ReminderTrigger.beforeEnd => ReminderText.beforeEnd,
  ReminderTrigger.civilTime => ReminderText.civilTime,
};

/// Summarizes one definition with the locale's numbers and time format.
String describeReminder(BuildContext context, ReminderDefinition definition) {
  final label = _triggerText(definition.trigger).of(context);
  if (definition.trigger == ReminderTrigger.civilTime) {
    final time = TimeOfDay(
      hour: definition.minutes ~/ 60,
      minute: definition.minutes % 60,
    );
    return '$label · ${time.format(context)} · ${_namedZone(definition.zone!)}';
  }
  if (definition.minutes == 0) return label;
  final minutes = MaterialLocalizations.of(context)
      .formatDecimal(definition.minutes);
  final unit = definition.minutes == 1
      ? ReminderText.minuteUnit
      : ReminderText.minutesUnit;
  return '$minutes ${unit.of(context)} ${label.toLowerCase()}';
}

/// Isolates LTR IANA identifiers embedded in bidirectional summaries.
String _namedZone(String zone) => '\u2066$zone\u2069';

/// Modal draft for a single definition. The platform permission workflow is
/// independent of this editor and no portable write happens here.
final class _DefinitionDialog extends StatefulWidget {
  /// Edits [original] or starts a new value distinct from [others].
  const _DefinitionDialog({
    required this.shape,
    required this.original,
    required this.others,
    required this.resolver,
    required this.identity,
    required this.owner,
  });

  /// Shape temporarily pinned for this modal draft.
  final ScheduleShape shape;

  /// Existing value under edit, excluded from duplicate checks.
  final ReminderDefinition? original;

  /// Other definitions in the same complete configuration.
  final List<ReminderDefinition> others;

  /// Validates explicitly entered named zones offline.
  final ScheduleTemporalResolver resolver;

  /// Profile authority that revokes the dialog even while its parent is hidden.
  final CurrentUserProvider? identity;

  /// Profile captured before the dialog push, even if its first build is delayed.
  final String? owner;

  /// Owns the form controllers and any in-flight wall time picker.
  @override
  State<_DefinitionDialog> createState() => _DefinitionDialogState();
}

/// Retains invalid input until the user corrects it or dismisses the modal.
final class _DefinitionDialogState extends State<_DefinitionDialog> {
  /// Pinned trigger choices derived from the shape when the dialog opened.
  late final _allowedTriggers = _allowed(widget.shape);

  /// Keeps an existing choice only if it still fits the selected shape.
  late ReminderTrigger _trigger =
      _allowedTriggers.contains(widget.original?.trigger)
      ? widget.original!.trigger
      : _allowedTriggers.first;

  /// Raw integer text, with Arabic and Persian numerals accepted on submission.
  late final _minutes = TextEditingController(
    text: (widget.original?.minutes ?? 0) > 0 && widget.original?.zone == null
        ? widget.original!.minutes.toString()
        : '',
  );

  /// Raw named zone, never seeded from the current device.
  late final _zone = TextEditingController(text: widget.original?.zone);

  /// Explicitly selected civil minute. Null until picked for a new reminder.
  late TimeOfDay? _wall = widget.original?.zone == null
      ? null
      : TimeOfDay(
          hour: widget.original!.minutes ~/ 60,
          minute: widget.original!.minutes % 60,
        );

  /// Localized validation reason for the last attempted submit.
  ReminderText? _error;

  /// Subscription fencing the draft across profile changes.
  StreamSubscription<Object?>? _profiles;

  /// A revoked dialog never exposes its former draft, even after switching back.
  bool _revoked = false;

  /// Pins the active profile before the dialog displays any saved values.
  @override
  void initState() {
    super.initState();
    final identity = widget.identity;
    if (identity == null) return;
    _revoked = identity.userId != widget.owner;
    _profiles = identity.userChanges.listen(
      (user) {
        if (user?.id != widget.owner) _revoke();
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
  }

  /// Permanently hides the former profile's dialog content.
  void _revoke() {
    if (mounted && !_revoked) setState(() => _revoked = true);
  }

  /// Releases controller resources on cancellation or completion.
  @override
  void dispose() {
    unawaited(_profiles?.cancel());
    _minutes.dispose();
    _zone.dispose();
    super.dispose();
  }

  /// Opens the localized dial and text modes in a keyboard-aware viewport.
  /// Only explicit confirmation replaces the current draft wall minute.
  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _wall ?? const TimeOfDay(hour: 9, minute: 0),
      builder: (context, picker) =>
          _ReminderTimePickerViewport(picker: picker!),
    );
    if (!mounted || selected == null) return;
    setState(() {
      _wall = selected;
      _error = null;
    });
  }

  /// Normalizes only supported digit sets before parsing the elapsed integer.
  int? _parseOffset() {
    final text = _minutes.text.trim().replaceAllMapped(
      RegExp('[۰-۹٠-٩]'),
      (m) => ((m[0]!.codeUnitAt(0) & 0x0f)).toString(),
    );
    return RegExp(r'^\d+$').hasMatch(text) ? int.tryParse(text) : null;
  }

  /// Validates the draft against the domain constructors and existing values.
  void _apply() {
    if (_revoked || widget.identity?.userId != widget.owner) return;
    final civil = _trigger == ReminderTrigger.civilTime;
    final offset =
        _trigger == ReminderTrigger.beforeStart ||
        _trigger == ReminderTrigger.beforeEnd;
    final zone = civil ? _zone.text.trim() : null;
    final wall = _wall;
    if (civil &&
        (wall == null || widget.resolver.timezones.lookup(zone!) == null)) {
      setState(() => _error = ReminderText.invalidZone);
      return;
    }
    try {
      final definition = ReminderDefinition(
        _trigger,
        minutes: civil
            ? wall!.hour * 60 + wall.minute
            : offset
            ? _parseOffset() ?? 0
            : 0,
        zone: zone,
      );
      if (widget.others.contains(definition)) {
        setState(() => _error = ReminderText.duplicate);
        return;
      }
      Navigator.of(context).pop(definition);
    } on ArgumentError {
      setState(
        () => _error = civil
            ? ReminderText.invalidZone
            : ReminderText.invalidOffset,
      );
    }
  }

  /// Uses a scrollable modal so fields and actions remain accessible with IME
  /// and large text at compact sizes. IANA text retains LTR entry in Persian.
  @override
  Widget build(BuildContext context) {
    if (_revoked) {
      return AlertDialog(
        content: Text(ReminderText.profileChanged.of(context)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(ReminderText.cancel.of(context)),
          ),
        ],
      );
    }
    final civil = _trigger == ReminderTrigger.civilTime;
    final offset =
        _trigger == ReminderTrigger.beforeStart ||
        _trigger == ReminderTrigger.beforeEnd;
    return AlertDialog(
      scrollable: true,
      title: Text(
        (widget.original == null ? ReminderText.add : ReminderText.edit).of(
          context,
        ),
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<ReminderTrigger>(
              initialValue: _trigger,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: ReminderText.trigger.of(context),
              ),
              items: [
                for (final trigger in _allowedTriggers)
                  DropdownMenuItem(
                    value: trigger,
                    child: Text(_triggerText(trigger).of(context)),
                  ),
              ],
              onChanged: (value) => setState(() {
                _trigger = value!;
                _error = null;
              }),
            ),
            if (offset)
              TextField(
                controller: _minutes,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: ReminderText.minutes.of(context),
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
            if (civil) ...[
              const SizedBox(height: ZamaanDesign.space),
              OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.schedule),
                label: Text(
                  _wall?.format(context) ?? ReminderText.chooseTime.of(context),
                ),
              ),
              TextField(
                controller: _zone,
                textDirection: TextDirection.ltr,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: ReminderText.timezone.of(context),
                  helperText: ReminderText.zoneHint.of(context),
                  helperMaxLines: 2,
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
            ],
            if (_error case final error?)
              Semantics(
                liveRegion: true,
                child: Text(
                  error.of(context),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(ReminderText.cancel.of(context)),
        ),
        FilledButton(
          onPressed: _apply,
          child: Text(ReminderText.apply.of(context)),
        ),
      ],
    );
  }
}

/// Keeps the Material time picker usable with small text and keyboard insets.
final class _ReminderTimePickerViewport extends StatelessWidget {
  /// Wraps the same [picker] across keyboard and dial/input mode changes.
  const _ReminderTimePickerViewport({required this.picker});

  /// The framework dialog that owns selection, validation and localization.
  final Widget picker;

  /// Applies keyboard insets outside the scroll view and keeps the picker's
  /// text at least its default size so its fixed minimum height is attainable.
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: media.viewInsets,
      child: MediaQuery(
        data: media
            .removeViewInsets(
              removeLeft: true,
              removeTop: true,
              removeRight: true,
              removeBottom: true,
            )
            // The input dialog scales its preferred height with text size but
            // keeps a fixed minimum. At 0.81 its preferred 252 dp becomes 204
            // dp, below the 216 dp minimum even when the screen has room.
            .copyWith(textScaler: media.textScaler.clamp(minScaleFactor: 1)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Reserve enough height for either entry mode after dialog padding.
            // When the IME leaves less room, scroll instead of shrinking it.
            const minimumLayoutHeight = 360.0;
            final height = constraints.maxHeight < minimumLayoutHeight
                ? minimumLayoutHeight
                : constraints.maxHeight;
            return SingleChildScrollView(
              primary: false,
              child: SizedBox(height: height, child: picker),
            );
          },
        ),
      ),
    );
  }
}
