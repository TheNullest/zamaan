// Collects optional local profile details; delegates local creation without requiring a
// network account.
//
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/features/recovery/recovery_entry.dart';

import '../viewmodels/auth_bootstrap_viewmodel.dart';

/// Collects optional local profile details; delegates local creation without requiring a
/// network account.
class AuthBootstrapScreen extends StatefulWidget {
  /// Creates AuthBootstrapScreen from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [viewModel]: Injected local-onboarding presentation owner.
  const AuthBootstrapScreen({super.key, required this.viewModel});

  /// Injected local-onboarding presentation owner.
  final AuthBootstrapViewModel viewModel;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<AuthBootstrapScreen> createState() => _AuthBootstrapScreenState();
}

/// Internal auth bootstrap screen state view lifecycle/draft state; resources are
/// released on disposal.
class _AuthBootstrapScreenState extends State<AuthBootstrapScreen> {
  /// Controller retaining the display name controller text draft on failure; disposed with
  /// the editor.
  final _displayNameController = TextEditingController();

  /// Controller retaining the email controller text draft on failure; disposed with the
  /// editor.
  final _emailController = TextEditingController();

  /// Presentation owner supplied by the widget; the view does not resolve a second
  /// instance.
  AuthBootstrapViewModel get _viewModel => widget.viewModel;

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  /// Submits local profile input and navigates only after persisted success.
  Future<void> _submit() async {
    final name = _displayNameController.text.trim();
    final email = _emailController.text.trim().isEmpty
        ? null
        : _emailController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a display name')),
      );
      return;
    }

    setState(() {});

    final success = await _viewModel.createLocalUser(
      displayName: name,
      email: email,
    );
    if (success) {
      if (!mounted) return;
      context.go(RoutePaths.tasks);
    } else {
      final msg = _viewModel.error ?? 'Failed to create user';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners. Recovery can run before a local identity exists.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Welcome to Zamaan')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _displayNameController,
                  decoration: const InputDecoration(labelText: 'Display name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email (optional)',
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedBuilder(
                  animation: _viewModel,
                  builder: (context, _) {
                    return ElevatedButton(
                      onPressed: _viewModel.isLoading ? null : _submit,
                      child: _viewModel.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Continue locally'),
                    );
                  },
                ),
                if (RecoveryEntry.maybeOf(context) != null) ...[
                  const SizedBox(height: 16),
                  AnimatedBuilder(
                    animation: _viewModel,
                    builder: (_, _) => RecoveryEntryButton(
                      fresh: true,
                      enabled: !_viewModel.isLoading,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
