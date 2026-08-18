import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/utils/validators/email_validator.dart';
import 'package:zamaan/core/utils/validators/name_validator.dart';
import '../viewmodels/auth_bootstrap_viewmodel.dart';

class AuthBootstrapScreen extends StatefulWidget {
  const AuthBootstrapScreen({super.key});

  @override
  State<AuthBootstrapScreen> createState() => _AuthBootstrapScreenState();
}

class _AuthBootstrapScreenState extends State<AuthBootstrapScreen> {
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _viewModel = AuthBootstrapViewModel();

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    final name = _displayNameController.text.trim();
    final email = _emailController.text.trim().isEmpty ? null : _emailController.text.trim();

    final nameResult = NameValidator.validateName(
      name,
      fieldName: 'Display name',
      allowSpaces: true,
    );
    if (!nameResult.isValid) {
      _showMessage(nameResult.errorMessage ?? 'Please enter a valid display name');
      return;
    }

    if (email != null) {
      final emailResult = EmailValidator.validate(email);
      if (!emailResult.isValid) {
        _showMessage(emailResult.errorMessage ?? 'Please enter a valid email address');
        return;
      }
    }

    setState(() {});

    final success = await _viewModel.createLocalUser(
      displayName: nameResult.name ?? name,
      email: email,
    );
    if (!mounted) return;
    if (success) {
      context.go('/tasks');
    } else {
      _showMessage(_viewModel.error ?? 'Failed to create user');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Auth Bootstrap')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _displayNameController,
              maxLength: 50,
              decoration: const InputDecoration(labelText: 'Display name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              maxLength: 254,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email (optional)'),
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
                      : const Text('Create local user'),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
