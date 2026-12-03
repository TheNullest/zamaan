import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

class LocalProfileScreen extends StatefulWidget {
  const LocalProfileScreen({
    super.key,
    required this.repository,
    required this.identity,
  });
  final UserRepository repository;
  final CurrentUserProvider identity;
  @override
  State<LocalProfileScreen> createState() => _LocalProfileScreenState();
}

class _LocalProfileScreenState extends State<LocalProfileScreen> {
  late final _name = TextEditingController(
    text: widget.identity.currentUser?.displayName,
  );
  late final _email = TextEditingController(
    text: widget.identity.currentUser?.email,
  );
  bool _saving = false;
  String? _error;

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

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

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
      ],
    ),
  );
}
