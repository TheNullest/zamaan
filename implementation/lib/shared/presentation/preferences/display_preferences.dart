import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Profile-local presentation density, independent of theme and business state.
enum DisplayMode {
  /// Start with essential inputs and disclose advanced configuration on request.
  simple('Simple Mode'),

  /// Show the full supported configuration.
  advanced('Advanced Mode');

  /// Associates each stable persisted name with its user-facing [label].
  const DisplayMode(this.label);

  /// Mode selector text; not the stored preference value.
  final String label;

  /// Presents the committed mode in the effective workspace language. The
  /// stable enum name used for storage is unchanged.
  String localizedLabel(BuildContext context) =>
      Localizations.localeOf(context).languageCode != 'fa'
      ? label
      : switch (this) {
          DisplayMode.simple => 'حالت ساده',
          DisplayMode.advanced => 'حالت پیشرفته',
        };
}

/// Composition-owned presentation preference, using the existing local string
/// store. It never writes to SQLite or participates in workflow validation.
final class DisplayPreferences extends ChangeNotifier {
  /// Observes [identity] and loads the selected profile from the injected store.
  /// A missing or unrecognized value starts in Simple Mode.
  DisplayPreferences(this._storage, CurrentUserProvider identity) {
    _subscription = identity.userChanges.listen((user) => _select(user?.id));
    _select(identity.currentUser?.id);
  }

  /// Existing platform key/value adapter; independently replaceable in tests.
  final FlutterSecureStorageWrapper _storage;

  /// Cancelled when the composition root disposes this notifier.
  late final StreamSubscription<Object?> _subscription;

  /// Current owner used to namespace preferences; null before onboarding.
  String? _owner;

  /// Profile-selection token; stale reads/writes may not update a new profile.
  int _selection = 0;

  /// Guards notifications after disposal, including late plugin completions.
  bool _disposed = false;

  /// Last successfully loaded or saved mode for the active owner.
  DisplayMode _mode = DisplayMode.simple;

  /// Serializes one operation per selected profile.
  bool _busy = false;

  /// User-visible preference failure; separate from schedule save errors.
  String? _error;

  /// Current committed display mode.
  DisplayMode get mode => _mode;

  /// Whether the active profile has an outstanding preference operation.
  bool get busy => _busy;

  /// Last failure, or null when the active preference is available.
  String? get error => _error;

  /// Whether a local profile can select a preference.
  bool get available => _owner != null;

  /// Stable namespaced key; no credentials or application records share it.
  String _key(String owner) => 'display-mode.v1.$owner';

  /// Switches the preference owner without reacting to display-name edits.
  void _select(String? owner) {
    if (_owner == owner) return;
    _owner = owner;
    final selection = ++_selection;
    _mode = DisplayMode.simple;
    _error = null;
    _busy = owner != null;
    notifyListeners();
    if (owner != null) unawaited(_load(owner, selection));
  }

  /// Awaits the local read for [owner] and publishes only a still-current result.
  Future<void> _load(String owner, int selection) async {
    try {
      final stored = await _storage.read(_key(owner));
      if (!_disposed && selection == _selection) {
        _mode = stored == DisplayMode.advanced.name
            ? DisplayMode.advanced
            : DisplayMode.simple;
      }
    } catch (_) {
      if (!_disposed && selection == _selection) {
        _error = 'Could not load the saved display mode.';
      }
    } finally {
      _finish(selection);
    }
  }

  /// Reload the stored preference after a failure, without writing the fallback.
  Future<void> retry() async {
    final owner = _owner;
    if (owner == null || _busy || _disposed) return;
    _busy = true;
    _error = null;
    notifyListeners();
    await _load(owner, _selection);
  }

  /// Persists [mode] before switching the UI. On failure it retains the last
  /// displayed mode and reports the error without changing any draft.
  Future<void> setMode(DisplayMode mode) async {
    final owner = _owner;
    if (_disposed || owner == null || _busy) return;
    final selection = _selection;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _storage.write(key: _key(owner), value: mode.name);
      if (!_disposed && selection == _selection) _mode = mode;
    } catch (_) {
      if (!_disposed && selection == _selection) {
        _error = 'Could not save the display mode. Try again.';
      }
    } finally {
      _finish(selection);
    }
  }

  /// Unlocks only the operation belonging to the current profile.
  void _finish(int selection) {
    if (_disposed || selection != _selection) return;
    _busy = false;
    notifyListeners();
  }

  /// Stops identity observation and ignores any late platform completion.
  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

/// Provides display preferences to routed views without recreating their state.
final class DisplayModeScope extends InheritedNotifier<DisplayPreferences> {
  /// Exposes the composition-owned [preferences] to [child].
  const DisplayModeScope({
    super.key,
    required DisplayPreferences preferences,
    required super.child,
  }) : super(notifier: preferences);

  /// Observes committed preference changes; isolated hosts may omit the scope.
  static DisplayPreferences? watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DisplayModeScope>()?.notifier;
}

/// Discoverable, accessible mode switch shared by settings and the editor.
final class DisplayModePicker extends StatelessWidget {
  /// The optional [compact] variant uses a settings icon plus the current mode.
  const DisplayModePicker({super.key, this.compact = false});

  /// Fits the app bar. The editor surfaces preference errors below the form;
  /// the standalone settings control reports them directly.
  final bool compact;

  /// Offers both modes and reports storage failures without affecting the view.
  /// In a compact toolbar the full mode name is available through the tooltip
  /// below a phone-width threshold, leaving space for the route title.
  @override
  Widget build(BuildContext context) {
    final preferences = DisplayModeScope.watch(context);
    if (preferences == null || !preferences.available) {
      return const SizedBox.shrink();
    }
    final iconOnly =
        compact &&
        MediaQuery.sizeOf(context).width <
            440 * MediaQuery.textScalerOf(context).scale(1);
    final persian = Localizations.localeOf(context).languageCode == 'fa';
    final currentMode = preferences.mode.localizedLabel(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MenuAnchor(
          menuChildren: [
            for (final mode in DisplayMode.values)
              MenuItemButton(
                leadingIcon: Icon(
                  mode == preferences.mode
                      ? Icons.check
                      : Icons.circle_outlined,
                ),
                onPressed: () => unawaited(preferences.setMode(mode)),
                child: Semantics(
                  selected: mode == preferences.mode,
                  child: Text(mode.localizedLabel(context)),
                ),
              ),
          ],
          builder: (context, controller, _) {
            final toggle = preferences.busy
                ? null
                : () => controller.isOpen
                      ? controller.close()
                      : controller.open();
            // Leave room for the route title and navigation button at large
            // text sizes without locking the user out of the mode menu.
            if (iconOnly) {
              return IconButton(
                onPressed: toggle,
                tooltip:
                    '${persian ? 'حالت نمایش' : 'Display mode'}: $currentMode',
                icon: const Icon(Icons.tune),
              );
            }
            return OutlinedButton.icon(
              onPressed: toggle,
              icon: Icon(compact ? Icons.tune : Icons.view_agenda_outlined),
              label: Text(currentMode, maxLines: 1),
            );
          },
        ),
        if (!compact && preferences.error != null)
          Text(
            persian
                ? 'بارگیری یا ذخیرهٔ حالت نمایش ممکن نشد.'
                : preferences.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}
