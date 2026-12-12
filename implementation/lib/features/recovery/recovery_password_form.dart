import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import 'recovery_contracts.dart';
import 'recovery_text.dart';

/// Short-lived password inputs. Only the exact validated entry is handed off.
final class RecoveryPasswordForm extends StatefulWidget {
  /// Requires [confirmation] for export. [submit] consumes the password once.
  const RecoveryPasswordForm({
    super.key,
    required this.confirmation,
    required this.submitLabel,
    required this.submit,
  });

  /// Whether this operation issues a new password-protected backup.
  final bool confirmation;

  /// Localized action identifies whether submission opens a source picker.
  final RecoveryText submitLabel;

  /// Takes the exact, ephemeral password after field/confirmation checks.
  final ValueChanged<String> submit;

  /// Keeps text and focus state limited to the currently visible form.
  @override
  State<RecoveryPasswordForm> createState() => _RecoveryPasswordFormState();
}

/// Owns the form controllers, never storing their values in the Cubit or route.
final class _RecoveryPasswordFormState extends State<RecoveryPasswordForm> {
  /// The single primary field control.
  final _primary = TextEditingController();

  /// Allocated with the form and used only when exporting.
  final _confirmation = TextEditingController();

  /// Holds only a localization key for the validation error.
  RecoveryText? _error;

  /// Guards keyboard/toolbar submissions from the departing form.
  bool _submitted = false;

  /// Transfers the exact value and clears both controllers before invoking
  /// application work. Managed strings are released by ownership, not wiped.
  void _submit() {
    if (_submitted) return;
    final password = _primary.text;
    final error = switch (password) {
      '' => RecoveryText.passwordEmpty,
      _ when widget.confirmation && _confirmation.text != password =>
        RecoveryText.passwordMismatch,
      _ when password.length > RecoveryLimits.passwordBytes =>
        RecoveryText.passwordLimit,
      _ => _validateUnicode(password),
    };
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    _submitted = true;
    _primary.clear();
    _confirmation.clear();
    FocusScope.of(context).unfocus();
    widget.submit(password);
  }

  /// Rejects unpaired surrogates and oversize UTF-8 rather than altering the
  /// submitted text. The engine independently enforces the same boundary.
  RecoveryText? _validateUnicode(String value) {
    if (value.runes.any((rune) => rune >= 0xd800 && rune <= 0xdfff)) {
      return RecoveryText.passwordInvalid;
    }
    return utf8.encode(value).length > RecoveryLimits.passwordBytes
        ? RecoveryText.passwordLimit
        : null;
  }

  /// Clears and releases both fields on navigation or scene teardown, including
  /// a form dismissed before submission.
  @override
  void dispose() {
    _primary.clear();
    _confirmation.clear();
    _primary.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  /// Localized single-use inputs use the same keyboard flow on mobile and PC.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _PasswordField(
        controller: _primary,
        label: RecoveryText.password,
        submit: widget.confirmation ? null : _submit,
      ),
      if (widget.confirmation) ...[
        const SizedBox(height: ZamaanDesign.space),
        _PasswordField(
          controller: _confirmation,
          label: RecoveryText.passwordAgain,
          submit: _submit,
        ),
      ],
      if (_error case final error?) ...[
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            error.inContext(context),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
      const SizedBox(height: ZamaanDesign.space),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton(
          onPressed: _submit,
          child: Text(widget.submitLabel.inContext(context)),
        ),
      ),
    ],
  );
}

/// Visibility is deliberate and local to each field.
final class _PasswordField extends StatefulWidget {
  /// [controller] is owned by the short-lived form. With no [submit] the
  /// keyboard moves to the confirmation field.
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.submit,
  });

  /// Form-owned exact input buffer.
  final TextEditingController controller;

  /// Localized accessible label.
  final RecoveryText label;

  /// Optional final keyboard action.
  final VoidCallback? submit;

  /// Keeps each field's reveal state independent.
  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

/// A field remains private across its obscured and deliberately visible modes.
final class _PasswordFieldState extends State<_PasswordField> {
  /// Reveals the field only after an explicit toggle.
  bool _visible = false;

  /// Pasted values stay read-only so Flutter's one-line editor cannot strip
  /// their embedded line breaks on a later edit. Clearing allows fresh typing.
  bool _pasted = false;

  /// Prevents simultaneous clipboard reads and guards late platform replies.
  bool _readingClipboard = false;

  /// Localized clipboard read or input-budget failure, with no copied value.
  RecoveryText? _clipboardError;

  /// Guards desktop clipboard shortcuts in addition to the disabled selection
  /// toolbar. Only the deliberate button below reads clipboard contents.
  static const _clipboardShortcuts = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.keyC, control: true): DoNothingIntent(),
    SingleActivator(LogicalKeyboardKey.keyX, control: true): DoNothingIntent(),
    SingleActivator(LogicalKeyboardKey.keyV, control: true, shift: true):
        DoNothingIntent(),
    SingleActivator(LogicalKeyboardKey.keyC, meta: true): DoNothingIntent(),
    SingleActivator(LogicalKeyboardKey.keyX, meta: true): DoNothingIntent(),
    SingleActivator(LogicalKeyboardKey.insert, control: true):
        DoNothingIntent(),
    SingleActivator(LogicalKeyboardKey.delete, shift: true): DoNothingIntent(),
  };

  /// A deliberate, single read from the clipboard. The value is inserted
  /// directly so the one-line widget never filters it. The field stays
  /// obscured until explicitly shown, and stale clipboard replies are ignored.
  Future<void> _paste() async {
    if (_readingClipboard) return;
    final before = widget.controller.value;
    setState(() {
      _readingClipboard = true;
      _clipboardError = null;
    });
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } on PlatformException {
      // The OS owns clipboard access. Only the localized failure is surfaced.
    } on MissingPluginException {
      // Some runtimes omit clipboard services.
    }
    if (!mounted) return;
    setState(() {
      _readingClipboard = false;
      if (!identical(before, widget.controller.value)) return;
      if (text == null || text.isEmpty) {
        _clipboardError = RecoveryText.clipboardUnavailable;
        return;
      }
      if (text.length > RecoveryLimits.passwordBytes ||
          utf8.encode(text).length > RecoveryLimits.passwordBytes) {
        _clipboardError = RecoveryText.passwordLimit;
        return;
      }
      _visible = false;
      _pasted = true;
      widget.controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    });
  }

  /// Removes the exact pasted value before returning to ordinary editing.
  void _clearPaste() {
    widget.controller.clear();
    setState(() {
      _pasted = false;
      _visible = false;
      _clipboardError = null;
    });
  }

  /// No autofill group, suggestions or restorable state is supplied. Visibility
  /// changes and deliberate clipboard import preserve the exact controller.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyV, control: true): _paste,
          const SingleActivator(LogicalKeyboardKey.keyV, meta: true): _paste,
          const SingleActivator(LogicalKeyboardKey.insert, shift: true): _paste,
        },
        child: Shortcuts(
          shortcuts: _clipboardShortcuts,
          child: TextField(
            controller: widget.controller,
            obscureText: !_visible,
            readOnly: _pasted,
            enableInteractiveSelection: false,
            enableSuggestions: false,
            autocorrect: false,
            enableIMEPersonalizedLearning: false,
            enableInlinePrediction: false,
            spellCheckConfiguration: const SpellCheckConfiguration.disabled(),
            autofillHints: null,
            smartDashesType: SmartDashesType.disabled,
            smartQuotesType: SmartQuotesType.disabled,
            keyboardType: TextInputType.visiblePassword,
            textDirection: TextDirection.ltr,
            textInputAction: widget.submit == null
                ? TextInputAction.next
                : TextInputAction.done,
            onSubmitted: widget.submit == null ? null : (_) => widget.submit!(),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              labelText: widget.label.inContext(context),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _visible = !_visible),
                tooltip:
                    (_visible
                            ? RecoveryText.hidePassword
                            : RecoveryText.showPassword)
                        .inContext(context),
                icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
              ),
            ),
          ),
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: _readingClipboard
              ? null
              : (_pasted ? _clearPaste : _paste),
          child: Text(
            (_pasted ? RecoveryText.clearPassword : RecoveryText.pastePassword)
                .inContext(context),
          ),
        ),
      ),
      if (_clipboardError case final error?)
        Semantics(liveRegion: true, child: Text(error.inContext(context))),
    ],
  );
}
