// Edits local profile display fields; failed input is retained. This is not remote
// authentication.
//
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/features/recovery/recovery_entry.dart';

/// Edits local profile display fields; failed input is retained. This is not remote
/// authentication.
class LocalProfileScreen extends StatefulWidget {
  /// Creates LocalProfileScreen from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [repository]: Injected persistence contract; workflows do not resolve it globally.
  /// [identity]: Injected local-profile owner/selection, not remote authentication.
  const LocalProfileScreen({
    super.key,
    required this.repository,
    required this.identity,
  });

  /// Injected persistence contract; workflows do not resolve it globally.
  final UserRepository repository;

  /// Injected local-profile owner/selection, not remote authentication.
  final CurrentUserProvider identity;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<LocalProfileScreen> createState() => _LocalProfileScreenState();
}

/// Internal local profile screen state view lifecycle/draft state; resources are
/// released on disposal.
class _LocalProfileScreenState extends State<LocalProfileScreen> {
  /// Controller retaining the name text draft on failure; disposed with the editor.
  late final _name = TextEditingController(
    text: widget.identity.currentUser?.displayName,
  );

  /// Controller retaining the email text draft on failure; disposed with the editor.
  late final _email = TextEditingController(
    text: widget.identity.currentUser?.email,
  );

  /// Busy guard while awaiting a persisted mutation result.
  bool _saving = false;

  /// User-visible failure; failed writes retain editable input.
  String? _error;

  /// Serializes asynchronous mutation and clears busy state in finally; failure retains
  /// editable input.
  Future<void> _save() async {
    final user = widget.identity.currentUser;
    if (_saving || user == null) return;
    if (_name.text.trim().isEmpty) {
      setState(() {
        _error = 'Display name is required.';
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await widget.repository.updateUserProfile(
      user.copyWith(
        displayName: _name.text.trim(),
        email: _email.text.trim(),
        clearEmail: _email.text.trim().isEmpty,
      ),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
    });
    result.fold(
      (failure) => setState(() {
        _error = failure.message;
      }),
      (_) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Profile saved'))),
    );
  }

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners. The recovery action delegates to the startup-owned scene.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Local profile')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Your profile is stored on this device. No account is required.',
        ),
        TextField(
          key: const ValueKey('profile-name'),
          controller: _name,
          enabled: !_saving,
          decoration: const InputDecoration(labelText: 'Display name'),
        ),
        TextField(
          controller: _email,
          enabled: !_saving,
          decoration: const InputDecoration(labelText: 'Email (optional)'),
        ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save profile'),
        ),
        const SizedBox(height: 24),
        Text('Display mode', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        const DisplayModePicker(),
        const SizedBox(height: 24),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: RecoveryEntryButton(fresh: false, enabled: !_saving),
        ),
      ],
    ),
  );
}
