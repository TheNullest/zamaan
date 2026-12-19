import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/data/database/open_database_native.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart';
import 'package:zamaan/core/di/init_dependencies.dart';
import 'package:zamaan/features/recovery/recovery_access.dart';
import 'package:zamaan/features/recovery/recovery_cubit.dart';
import 'package:zamaan/features/recovery/recovery_engine.dart';
import 'package:zamaan/features/recovery/recovery_files.dart';
import 'package:zamaan/features/recovery/recovery_password_form.dart';
import 'package:zamaan/features/recovery/recovery_screen.dart';
import 'package:zamaan/features/recovery/recovery_text.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/main.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

import 'recovery_fixture.dart';
import 'recovery_golden.dart';

/// Exercises the actual startup scene, real review/restore engine and routed
/// workspace against temporary SQLite and one-shot synthetic document adapters.
void main() {
  testWidgets(
    'exact clipboard import preserves line breaks and keyboard focus',
    (tester) async {
      var pastes = 0;
      final handoff = <String>[];
      final secret = '  e\u0301\nگذرواژه 🔐  ';
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          pastes++;
          return {'text': secret};
        }
        if (call.method == 'Clipboard.setData') {
          fail('The password was copied.');
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final semantics = tester.ensureSemantics();
      await _mount(
        tester,
        MaterialApp(
          theme: ZamaanDesign.dark,
          home: Scaffold(
            body: RecoveryBody(
              child: RecoveryPasswordForm(
                confirmation: false,
                submitLabel: RecoveryText.continueAction,
                submit: handoff.add,
              ),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final editable = find.byType(EditableText);
      expect(tester.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
      await _capture(tester, 'en-dark-keyboard-focus');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(pastes, 1);
      expect(field.readOnly, isTrue);
      expect(field.obscureText, isTrue);
      expect(field.controller!.text, secret);
      expect(
        find.bySemanticsLabel(RecoveryText.continueAction.english),
        findsOneWidget,
      );
      await _tap(tester, RecoveryText.continueAction.english);
      expect(handoff, [secret]);
      expect(field.controller!.text, isEmpty);
      expect(find.text(secret), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets(
    'cancellation before Android launch does not create a provider document',
    (tester) async {
      const channel = MethodChannel('test/recovery_documents');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async {
        fail('A cancelled operation invoked the platform picker.');
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final output = const AndroidRecoveryFiles(channel).output();
      final cancellation = RecoveryCancellation();
      final pending = output.publish(Uint8List(20), cancellation);
      cancellation.cancel();
      await tester.pump();
      expect(await pending, RecoveryStatus.cancelled);
    },
  );

  test('activation requires an isolated native evaluation build', () {
    expect(
      _configuration(TargetPlatform.windows, '').access,
      RecoveryAccess.productionGated,
    );
    expect(
      _configuration(TargetPlatform.windows, '../store').access,
      RecoveryAccess.productionGated,
    );
    expect(
      _configuration(TargetPlatform.windows, 'trial\n').access,
      RecoveryAccess.productionGated,
    );
    expect(_configuration(TargetPlatform.windows, 'trial').slot, 'trial');
    expect(
      _configuration(
        TargetPlatform.android,
        'android',
        package: 'com.rohaan.zamaan',
      ).access,
      RecoveryAccess.productionGated,
    );
    expect(
      _configuration(
        TargetPlatform.android,
        'android',
        package: 'com.rohaan.zamaan.recoveryevaluation',
      ).slot,
      'android',
    );
    expect(
      _configuration(TargetPlatform.windows, 'trial', web: true).access,
      RecoveryAccess.unsupported,
    );
    expect(
      _configuration(TargetPlatform.linux, 'trial').access,
      RecoveryAccess.unsupported,
    );
  });

  testWidgets(
    'Persian failed startup guides safe retry without raw diagnostics',
    (tester) async {
      var opens = 0;
      final retryFinished = Completer<void>();
      await _mount(
        tester,
        ZamaanStartup(
          initialize: () async {
            opens++;
            if (opens > 1) await retryFinished.future;
            throw StateError('PRIVATE sqlite diagnostic');
          },
          access: RecoveryAccess.unsupported,
          locale: const Locale('fa'),
        ),
        size: const Size(340, 580),
      );
      await tester.pumpAndSettle();
      final title = find.text(RecoveryText.storageFailed.persian);
      expect(Directionality.of(tester.element(title)), TextDirection.rtl);
      expect(find.text(RecoveryText.unsupported.persian), findsOneWidget);
      expect(find.textContaining('PRIVATE'), findsNothing);
      await _capture(tester, 'fa-storage-guidance');
      final retry = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, RecoveryText.retry.persian),
      );
      retry.onPressed!();
      retry.onPressed!();
      expect(opens, 2);
      retryFinished.complete();
      await tester.pumpAndSettle();
      expect(opens, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'production onboarding explains the gate without a file operation',
    (tester) async {
      final fixture = _Fixture();
      try {
        await fixture.open(tester, access: RecoveryAccess.productionGated);
        await _enterFresh(tester);
        expect(find.text(RecoveryText.gated.english), findsOneWidget);
        // A release-gated overview must not offer either file operation.
        expect(
          find.widgetWithText(FilledButton, RecoveryText.export.english),
          findsNothing,
        );
        expect(
          find.widgetWithText(FilledButton, RecoveryText.restore.english),
          findsNothing,
        );
        expect(fixture.input.reads, 0);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Continue locally'), findsOneWidget);
      } finally {
        await fixture.close(tester);
      }
    },
  );

  testWidgets(
    'English Settings export matches exact Unicode and accepts only verified output',
    (tester) async {
      final fixture = _Fixture(seed: 'old');
      try {
        await fixture.open(tester, size: const Size(1120, 800));
        await _enterSettings(tester);
        // Desktop actions must sit inside their own explanatory sections.
        _expectOverviewAction(
          RecoveryText.contents.english,
          RecoveryText.export.english,
        );
        _expectOverviewAction(
          RecoveryText.beforeRestore.english,
          RecoveryText.restore.english,
        );
        await _capture(tester, 'en-settings-overview');
        await _tap(tester, RecoveryText.export.english);
        final fields = find.byType(TextField);
        expect(fields, findsNWidgets(2));
        expect(
          tester
              .widgetList<TextField>(fields)
              .every(
                (field) =>
                    field.obscureText &&
                    !field.enableInteractiveSelection &&
                    field.autocorrect == false &&
                    field.autofillHints == null,
              ),
          isTrue,
        );
        await tester.tap(
          find.byTooltip(RecoveryText.showPassword.english).first,
        );
        await tester.pump();
        expect(tester.widget<TextField>(fields.first).obscureText, isFalse);
        await tester.tap(find.byTooltip(RecoveryText.hidePassword.english));
        await tester.pump();
        final secret = recoveryTestPassword;
        await tester.enterText(fields.first, secret);
        await tester.enterText(fields.last, secret.trim());
        await _tap(tester, RecoveryText.continueAction.english);
        expect(
          find.text(RecoveryText.passwordMismatch.english),
          findsOneWidget,
        );
        expect(fixture.output.bytes, isNull);
        await tester.enterText(fields.last, secret);
        final controllers = tester
            .widgetList<TextField>(fields)
            .map((field) => field.controller!)
            .toList();
        final submit = find.widgetWithText(
          FilledButton,
          RecoveryText.continueAction.english,
        );
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        expect(
          controllers.map((controller) => controller.text),
          everyElement(isEmpty),
        );
        await _wait(
          tester,
          () => find.text(RecoveryText.exported.english).evaluate().isNotEmpty,
        );
        expect(find.byType(TextField), findsNothing);
        final source = await tester.runAsync(
          () => installationRecovery!.prepare(
            RecoveryTestFile(fixture.output.bytes),
            secret,
            RecoveryCancellation(),
          ),
        );
        expect(source!.value!.sourceProfile, 'old');
        await _tap(tester, RecoveryText.options.english);
        await _tap(tester, RecoveryText.export.english);
        await tester.enterText(fields.first, 'dismissed synthetic password');
        final dismissed = tester.widget<TextField>(fields.first).controller!;
        await _tap(tester, RecoveryText.back.english);
        expect(dismissed.text, isEmpty);
      } finally {
        await fixture.close(tester);
      }
    },
    skip: !_native,
  );

  testWidgets(
    'scoped picker cancellation owns navigation and rejects duplicate submissions',
    (tester) async {
      final input = _WaitingInput();
      final fixture = _Fixture(customInput: input);
      try {
        await fixture.open(tester);
        await _enterFresh(tester);
        await _tap(tester, RecoveryText.restore.english, buttonOnly: true);
        await tester.enterText(find.byType(TextField), recoveryTestPassword);
        final submit = find.widgetWithText(
          FilledButton,
          RecoveryText.chooseFile.english,
        );
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.tap(submit);
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(find.byType(RecoveryScreen), findsOneWidget);
        expect(input.opens, 1);
        await _tap(tester, RecoveryText.cancel.english);
        expect(input.cancellation!.requested, isTrue);
        expect(find.text(RecoveryText.cancelling.english), findsWidgets);
        input.closePicker.complete();
        await _wait(
          tester,
          () => find.text(RecoveryText.cancelled.english).evaluate().isNotEmpty,
        );
        expect(find.text(RecoveryText.checked.english), findsNothing);
      } finally {
        if (!input.closePicker.isCompleted) input.closePicker.complete();
        await fixture.close(tester);
      }
    },
    skip: !_native,
  );

  testWidgets(
    'fresh restoration survives graph disposal and opens the hydrated workspace',
    (tester) async {
      final fixture = _Fixture();
      try {
        await fixture.open(tester);
        final old = workspaceGraph.value;
        await _enterFresh(tester);
        await _prepare(tester);
        expect(find.text(RecoveryText.safety.english), findsNothing);
        expect(find.textContaining('Archive profile'), findsWidgets);
        expect(sl<CurrentUserProvider>().currentUser, isNull);
        await _tap(tester, RecoveryText.continueAction.english);
        expect(sl<CurrentUserProvider>().currentUser, isNull);
        await _tap(tester, RecoveryText.restoreFresh.english, buttonOnly: true);
        await _wait(
          tester,
          () => find.text(RecoveryText.restored.english).evaluate().isNotEmpty,
        );
        expect(fixture.input.reads, 1);
        expect(workspaceGraph.value, isNot(same(old)));
        expect(sl<CurrentUserProvider>().userId, 'golden');
        await _tap(tester, RecoveryText.openWorkspace.english);
        await tester.pumpAndSettle();
        expect(find.text('No tasks yet. Add your first task.'), findsOneWidget);
        expect(find.text('Continue locally'), findsNothing);
      } finally {
        await fixture.close(tester);
      }
    },
    skip: !_native,
  );

  testWidgets(
    'Persian review requires selection, fits large text and keeps every source profile',
    (tester) async {
      final fixture = _Fixture();
      try {
        await fixture.open(
          tester,
          locale: const Locale('fa'),
          size: const Size(375, 640),
          scale: 1.65,
          generate: true,
        );
        await _enterFresh(tester, persian: true);
        // Fresh onboarding at compact RTL/large text keeps restore reachable
        // without exposing export or separating it from its consequences.
        expect(
          find.widgetWithText(FilledButton, RecoveryText.export.persian),
          findsNothing,
        );
        _expectOverviewAction(
          RecoveryText.beforeRestore.persian,
          RecoveryText.restore.persian,
        );
        await _prepare(tester, persian: true);
        final title = find.text(RecoveryText.checked.persian);
        expect(Directionality.of(tester.element(title)), TextDirection.rtl);
        expect(find.text(RecoveryText.noSelection.persian), findsOneWidget);
        expect(
          find.widgetWithText(
            FilledButton,
            RecoveryText.continueAction.persian,
          ),
          findsNothing,
        );
        await _capture(tester, 'fa-compact-validated');
        await _tap(tester, RecoveryText.chooseProfile.persian);
        await tester.pumpAndSettle();
        final profile = find.textContaining('Long profile');
        expect(profile, findsOneWidget);
        expect(tester.widget<Text>(profile).data, contains('\u2068'));
        final tile = find.ancestor(
          of: profile,
          matching: find.byType(RadioListTile<String>),
        );
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        await _capture(tester, 'fa-compact-profile-picker');
        expect(tile.hitTestable(), findsOneWidget);
        await tester.tap(tile.hitTestable());
        await _wait(
          tester,
          () => find
              .text(RecoveryText.continueAction.persian)
              .evaluate()
              .isNotEmpty,
        );
        await _tap(tester, RecoveryText.continueAction.persian);
        await _capture(tester, 'fa-compact-confirmation');
        await _tap(tester, RecoveryText.restoreFresh.persian, buttonOnly: true);
        await _wait(
          tester,
          () => find.text(RecoveryText.restored.persian).evaluate().isNotEmpty,
        );
        expect(sl<CurrentUserProvider>().userId, 'other');
        final rows = await tester.runAsync(
          () => sl<SqlStore>().select('SELECT id FROM local_profiles').get(),
        );
        expect(
          rows!.map((row) => row.read<String>('id')),
          unorderedEquals(['owner', 'other']),
        );
        expect(tester.takeException(), isNull);
      } finally {
        await fixture.close(tester);
      }
    },
    skip: !_native,
  );

  testWidgets(
    'same-ID restore requires deliberate safety waiver and survives a stale review',
    (tester) async {
      final fixture = _Fixture(seed: 'golden');
      fixture.output.output = RecoveryStatus.exportUnverified;
      try {
        await fixture.open(tester);
        await _enterSettings(tester);
        await _prepare(tester);
        await _tap(tester, RecoveryText.export.english);
        final fields = find.byType(TextField);
        expect(
          tester
              .widgetList<TextField>(fields)
              .map((field) => field.controller!.text),
          everyElement(isEmpty),
        );
        await tester.enterText(fields.first, 'separate synthetic password');
        await tester.enterText(fields.last, 'separate synthetic password');
        await _tap(tester, RecoveryText.continueAction.english);
        await _wait(
          tester,
          () =>
              find.text(RecoveryText.unverified.english).evaluate().isNotEmpty,
        );
        expect(find.text(RecoveryText.exported.english), findsNothing);
        expect(
          find.widgetWithText(
            FilledButton,
            RecoveryText.continueAction.english,
          ),
          findsNothing,
        );
        await _tap(tester, RecoveryText.waiveSafety.english);
        final old = workspaceGraph.value;
        await tester.runAsync(
          () => sl<SqlStore>().write(
            'UPDATE local_profiles SET display_name = ? WHERE id = ?',
            ['Edited after review', 'golden'],
            {'local_profiles'},
          ),
        );
        await _tap(tester, RecoveryText.replace.english, buttonOnly: true);
        await _wait(
          tester,
          () => find
              .text(RecoveryText.destinationChanged.english)
              .evaluate()
              .isNotEmpty,
        );
        expect(workspaceGraph.value, same(old));
        await _tap(tester, RecoveryText.reviewAgain.english);
        await _wait(
          tester,
          () =>
              find.text(RecoveryText.waiveSafety.english).evaluate().isNotEmpty,
        );
        await _tap(tester, RecoveryText.waiveSafety.english);
        await _capture(tester, 'en-replacement-confirmation');
        await _tap(tester, RecoveryText.replace.english, buttonOnly: true);
        await _wait(
          tester,
          () => find.text(RecoveryText.restored.english).evaluate().isNotEmpty,
        );
        expect(workspaceGraph.value, isNot(same(old)));
        expect(sl<CurrentUserProvider>().userId, 'golden');
        expect(
          sl<CurrentUserProvider>().currentUser!.displayName,
          'Archive profile',
        );
      } finally {
        await fixture.close(tester);
      }
    },
    skip: !_native,
  );

  testWidgets('verified safety backup cannot cover edits made while saving it', (
    tester,
  ) async {
    // Use a disposable destination and hold publication after snapshot capture.
    final output = _WaitingOutput();
    final fixture = _Fixture(seed: 'golden', customOutput: output);
    try {
      await fixture.open(tester);
      await _enterSettings(tester);
      await _prepare(tester);
      await _tap(tester, RecoveryText.export.english);
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, 'separate synthetic password');
      await tester.enterText(fields.last, 'separate synthetic password');
      await _tap(tester, RecoveryText.continueAction.english);
      await _wait(tester, () => output.reachedPicker);

      // The archive can be verified even though the destination has advanced.
      await tester.runAsync(
        () => sl<SqlStore>().write(
          'UPDATE local_profiles SET display_name = ? WHERE id = ?',
          ['Edited during publication', 'golden'],
          {'local_profiles'},
        ),
      );
      output.finish();
      await _wait(
        tester,
        () => find.text(RecoveryText.checked.english).evaluate().isNotEmpty,
      );
      expect(find.text(RecoveryText.waiveSafety.english), findsOneWidget);
      expect(find.text(RecoveryText.safetyOutdated.english), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, RecoveryText.continueAction.english),
        findsNothing,
      );
      await _capture(tester, 'en-safety-backup-outdated');
    } finally {
      output.finish();
      await fixture.close(tester);
    }
  }, skip: !_native);

  testWidgets(
    'reminder retry preserves data success and never repeats replacement',
    (tester) async {
      final fixture = _Fixture(seed: 'old');
      fixture.gateway.current = ReminderCapability.unsupported;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      try {
        await fixture.open(tester);
        await _enterSettings(tester);
        await _prepare(tester);
        await _tap(tester, RecoveryText.continueAction.english);
        await _tap(tester, RecoveryText.replace.english, buttonOnly: true);
        await _wait(
          tester,
          () => find
              .text(RecoveryText.restoredPending.english)
              .evaluate()
              .isNotEmpty,
        );
        expect(
          find.text(RecoveryText.remindersPending.english),
          findsOneWidget,
        );
        final restored = workspaceGraph.value;
        fixture.gateway.current = ReminderCapability.exact;
        await _tap(tester, RecoveryText.retryReminders.english);
        await _wait(
          tester,
          () => find
              .text(RecoveryText.remindersReady.english)
              .evaluate()
              .isNotEmpty,
        );
        expect(workspaceGraph.value, same(restored));
        expect(fixture.input.reads, 1);
        expect(find.text(RecoveryText.restoredPending.english), findsOneWidget);
      } finally {
        await fixture.close(tester);
      }
    },
    skip: !_native,
  );

  testWidgets(
    'running timer in the visible profile requires the ordinary pause flow',
    (tester) async {
      final fixture = _Fixture(seed: 'old', timerOwner: 'old');
      try {
        await fixture.open(tester);
        await _enterSettings(tester);
        await _prepare(tester, waitForReview: false);
        await _wait(
          tester,
          () => find.text(RecoveryText.pause.english).evaluate().isNotEmpty,
        );
        expect(find.text(RecoveryText.retry.english), findsNothing);
        expect(find.text(RecoveryText.continueAction.english), findsNothing);
        await _tap(tester, RecoveryText.pause.english);
        await _wait(
          tester,
          () => find
              .text(RecoveryText.timerResolved.english)
              .evaluate()
              .isNotEmpty,
        );
        final row = await tester.runAsync(
          () => sl<SqlStore>().select(
            'SELECT state FROM time_sessions WHERE id = ?',
            ['running'],
          ).getSingle(),
        );
        expect(row!.read<String>('state'), 'paused');
        await _tap(tester, RecoveryText.retry.english);
        await _wait(
          tester,
          () => find
              .text(RecoveryText.continueAction.english)
              .evaluate()
              .isNotEmpty,
        );
        expect(fixture.input.reads, 1);
      } finally {
        await fixture.close(tester);
      }
    },
    skip: !_native,
  );

  testWidgets(
    'inaccessible timer stays blocked without recovery retry or profile switching',
    (tester) async {
      final fixture = _Fixture(seed: 'old', timerOwner: 'other');
      try {
        await fixture.open(tester);
        await _enterSettings(tester);
        await _prepare(tester, waitForReview: false);
        await _wait(
          tester,
          () => find
              .text(RecoveryText.timerBlocked.english)
              .evaluate()
              .isNotEmpty,
        );
        expect(
          find.text(RecoveryText.timerInaccessible.english),
          findsOneWidget,
        );
        expect(find.text(RecoveryText.pause.english), findsNothing);
        expect(find.text(RecoveryText.retry.english), findsNothing);
        expect(find.text(RecoveryText.continueAction.english), findsNothing);
      } finally {
        await fixture.close(tester);
      }
    },
    skip: !_native,
  );

  for (final rollback in [true, false]) {
    testWidgets(
      rollback ? 'verified rollback has no restored data message' : 'lost acknowledgement gates the scene until independent storage verification',
      (tester) async {
        final storage = ZamaanDatabase(NativeDatabase.memory());
        final sql = SqlStore(storage);
        // Keep real SQLite setup outside the widget test's fake clock. This
        // fixture deliberately reopens storage across worker callbacks.
        await tester.runAsync(() async {
          await storage.initialize();
          await seedRecoveryOwner(sql, 'original');
        });
        final workspace = _ResolutionWorkspace(sql, allowReopen: rollback);
        var destructiveAttempts = 0;
        final engine = RecoveryEngine(
          workspace: workspace,
          gateway: RecoveryTestGateway(),
          clock: () => recoveryTestClock,
          checkpoint: (stage) async {
            if (stage == RecoveryCheckpoint.replacementStarted) {
              destructiveAttempts++;
            }
            if (stage ==
                (rollback
                    ? RecoveryCheckpoint.deleted
                    : RecoveryCheckpoint.afterCommit)) {
              throw StateError('PRIVATE checkpoint diagnostic');
            }
          },
        );
        final input = RecoveryTestFile(base64Decode(recoveryGoldenBase64));
        final cubit = RecoveryCubit(engine, (
          input: () => input,
          output: RecoveryTestFile.new,
        ));
        try {
          await _mount(
            tester,
            MaterialApp(
              home: RecoveryScreen(
                access: RecoveryAccess.evaluation,
                fresh: false,
                cubit: cubit,
              ),
            ),
          );
          await _prepare(tester);
          await _tap(tester, RecoveryText.continueAction.english);
          await _tap(tester, RecoveryText.replace.english, buttonOnly: true);
          final label = rollback
              ? RecoveryText.rolledBack
              : RecoveryText.unknown;
          await _wait(
            tester,
            () => find.text(label.english).evaluate().isNotEmpty,
          );
          expect(find.textContaining('PRIVATE'), findsNothing);
          expect(find.text(RecoveryText.restored.english), findsNothing);
          expect(cubit.unresolved, !rollback);
          expect(workspace.gated, !rollback);
          if (!rollback) {
            await _tap(tester, RecoveryText.verifyStorage.english);
            await _wait(
              tester,
              () =>
                  find.text(RecoveryText.unknown.english).evaluate().isNotEmpty,
            );
            expect(workspace.gated, isTrue);
            expect(find.text(RecoveryText.openWorkspace.english), findsNothing);
            workspace.allowReopen = true;
            await _tap(tester, RecoveryText.verifyStorage.english);
            await _wait(
              tester,
              () => find
                  .text(RecoveryText.resolved.english)
                  .evaluate()
                  .isNotEmpty,
            );
            expect(workspace.gated, isFalse);
            expect(find.text(RecoveryText.restored.english), findsNothing);
          }
          expect(destructiveAttempts, 1);
          final selected = await tester.runAsync(
            () => sql
                .select('SELECT profile_id FROM local_profile_selection')
                .getSingle(),
          );
          expect(
            selected!.read<String>('profile_id'),
            rollback ? 'original' : 'golden',
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.runAsync(() async {
            await cubit.close();
            await storage.close();
          });
        }
      },
    );
  }
}

/// Recovery storage ownership is implemented on native Windows/Android only.
final _native = Platform.isWindows || Platform.isAndroid;

/// Test-only override for actual rendered evidence outside the repository.
const _screenshots = String.fromEnvironment('ZAMAAN_RECOVERY_SCREENSHOTS');

/// Uses the same policy with explicit test platform/package inputs.
RecoveryConfiguration _configuration(
  TargetPlatform platform,
  String requested, {
  String? package,
  bool web = false,
}) => RecoveryConfiguration.decide(
  platform: platform,
  web: web,
  requested: requested,
  androidPackage: package,
);

/// Bounds the viewport and keeps the actual output available for inspection.
Future<void> _mount(
  WidgetTester tester,
  Widget app, {
  Size size = const Size(900, 800),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  if (_screenshots.isNotEmpty) {
    await tester.runAsync(() async {
      final font = await File(
        '${Platform.environment['WINDIR']}/Fonts/segoeui.ttf',
      ).readAsBytes();
      await (FontLoader(
        'Roboto',
      )..addFont(Future.value(ByteData.sublistView(font)))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
  }
  await tester.pumpWidget(
    RepaintBoundary(key: const ValueKey('recovery-evidence'), child: app),
  );
}

/// Captures rendered pixels; ordinary test runs emit no screenshot artifacts.
Future<void> _capture(WidgetTester tester, String name) async {
  if (_screenshots.isEmpty) return;
  await tester.pumpAndSettle();
  final finder = find.byKey(const ValueKey('recovery-evidence'));
  final boundary = tester.renderObject<RenderRepaintBoundary>(finder);
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final rgba = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await File('$_screenshots/$name.png')
          .writeAsBytes(rgba.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

/// Advances real worker/SQLite callbacks and fake Flutter animation time.
Future<void> _wait(WidgetTester tester, bool Function() condition) async {
  final deadline = Stopwatch()..start();
  while (!condition()) {
    if (deadline.elapsed > const Duration(seconds: 15)) {
      fail(
        'Recovery condition timed out. Last scene: ${find.byType(Text).evaluate().map((element) => (element.widget as Text).data).whereType<String>().take(14).toList()}',
      );
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 12)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
}

/// Verifies action ownership by the explanatory panel, not just label presence.
void _expectOverviewAction(String heading, String action) {
  final section = find.ancestor(
    of: find.text(heading),
    matching: find.byType(EditorSection),
  );
  final button = find.widgetWithText(FilledButton, action);
  expect(section, findsOneWidget);
  expect(button, findsOneWidget);
  expect(find.descendant(of: section, matching: button), findsOneWidget);
}

/// Activates a visible real control, including below the compact viewport.
Future<void> _tap(
  WidgetTester tester,
  String label, {
  bool buttonOnly = false,
}) async {
  final target = buttonOnly
      ? find.widgetWithText(FilledButton, label)
      : find.text(label);
  expect(target, findsOneWidget);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target.hitTestable());
  await tester.pump();
}

/// Opens recovery from normal empty-store onboarding.
Future<void> _enterFresh(WidgetTester tester, {bool persian = false}) async {
  final label = persian
      ? RecoveryText.restore.persian
      : RecoveryText.restore.english;
  await _wait(tester, () => find.text(label).evaluate().isNotEmpty);
  await _tap(tester, label);
  await tester.pumpAndSettle();
}

/// Visits the production Settings route in the current graph.
Future<void> _enterSettings(WidgetTester tester) async {
  sl<GoRouter>().go(RoutePaths.settings);
  await _wait(
    tester,
    () => find.text(RecoveryText.title.english).evaluate().isNotEmpty,
  );
  await _tap(tester, RecoveryText.title.english);
  await tester.pumpAndSettle();
}

/// Reads one synthetic archive via the actual password/chooser action.
Future<void> _prepare(
  WidgetTester tester, {
  bool persian = false,
  bool waitForReview = true,
}) async {
  String text(RecoveryText copy) => persian ? copy.persian : copy.english;
  await _tap(tester, text(RecoveryText.restore), buttonOnly: true);
  await tester.ensureVisible(find.byType(TextField));
  await tester.enterText(find.byType(TextField), recoveryTestPassword);
  await _tap(tester, text(RecoveryText.chooseFile));
  if (waitForReview) {
    await _wait(
      tester,
      () => find.text(text(RecoveryText.checked)).evaluate().isNotEmpty,
    );
  }
}

/// A pending picker that acknowledges cancellation only when explicitly closed.
final class _WaitingInput implements RecoveryInput {
  /// Stops the simulated native picker.
  final closePicker = Completer<void>();

  /// Last request, used to assert the UI's cooperative cancellation signal.
  RecoveryCancellation? cancellation;

  /// One picker open is allowed across competing UI actions.
  int opens = 0;

  /// Retains ownership while the requester can only signal cancellation.
  @override
  Stream<List<int>> openRead(RecoveryCancellation cancellation) async* {
    opens++;
    this.cancellation = cancellation;
    await closePicker.future;
    throw const RecoveryInputCancelled();
  }
}

/// Disposable native destination and encrypted/fake platform boundaries.
final class _Fixture {
  /// [seed] is the current destination owner. [timerOwner] seeds an ordinary
  /// active timer, potentially on a second profile the UI cannot access.
  /// [customOutput] can hold the native acknowledgement during a test edit.
  _Fixture({this.seed, this.timerOwner, this.customInput, this.customOutput});

  /// Optional selected destination profile before startup.
  final String? seed;

  /// Owner whose running timer should block recovery.
  final String? timerOwner;

  /// Substitutes the known-good archive when testing a pending file operation.
  final RecoveryInput? customInput;

  /// Substitutes the normal verified output for a controlled publication.
  final RecoveryOutput? customOutput;

  /// Verified independent golden by default, replaced in the no-selection test.
  final input = RecoveryTestFile(base64Decode(recoveryGoldenBase64));

  /// Scoped synthetic output with switchable typed publication status.
  final output = RecoveryTestFile();

  /// Reminders use the accepted Cubit with a separate controllable gateway.
  final gateway = RecoveryTestGateway();

  /// Temp directory owned exclusively by this case.
  late final Directory _directory;

  /// Boots the normal app with a disposable native destination if supported.
  Future<void> open(
    WidgetTester tester, {
    RecoveryAccess access = RecoveryAccess.evaluation,
    Locale locale = const Locale('en'),
    Size size = const Size(900, 800),
    double scale = 1,
    bool generate = false,
  }) async {
    await tester.runAsync(() async {
      _directory = await Directory.systemTemp.createTemp(
        'zamaan-recovery-widgets-',
      );
      if (generate) {
        final db = ZamaanDatabase(NativeDatabase.memory());
        await db.initialize();
        final storage = SqlStore(db);
        try {
          await seedRecoveryOwner(storage, 'owner', select: false);
          await seedRecoveryOwner(storage, 'other', select: false);
          await storage.write(
            'UPDATE local_profiles SET display_name = ? WHERE id = ?',
            ['Long profile ' * 6 + 'نمایهٔ فارسی', 'other'],
            {'local_profiles'},
          );
          final engine = RecoveryEngine(
            workspace: _Source(storage),
            gateway: gateway,
            clock: () => recoveryTestClock,
          );
          expect(
            (await engine.export(
              input,
              recoveryTestPassword,
              RecoveryCancellation(),
            )).status,
            RecoveryStatus.exported,
          );
        } finally {
          await db.close();
        }
      }
    });
    final file = File('${_directory.path}/widget.sqlite');
    await _mount(
      tester,
      ZamaanStartup(
        initialize: () async {
          if (seed case final id?) {
            final db = ZamaanDatabase(NativeDatabase(file));
            await db.initialize();
            try {
              await _seed(SqlStore(db), id);
            } finally {
              await db.close();
            }
          }
          await init(
            installationOpener: () async => (
              open: () => openCheckedNativeDatabase(file),
              reopen: () => openCheckedNativeDatabase(file, existing: true),
              release: () async {},
              exclusive: _native,
            ),
            clock: () => recoveryTestClock,
            monotonicClock: () => Duration.zero,
            reminderGateway: gateway,
            preferenceStorage: RecoveryEvaluationPreferences(),
          );
        },
        access: access,
        recoveryEngine: () => installationRecovery,
        recoveryFiles: (
          input: () => customInput ?? input,
          output: () => customOutput ?? output,
        ),
        locale: locale,
      ),
      size: size,
      scale: scale,
    );
    await _wait(tester, () => workspaceGraph.value != null);
    await tester.pump(const Duration(milliseconds: 350));
  }

  /// Seeds an authorized profile and an optional legitimate open timer interval.
  Future<void> _seed(SqlStore sql, String id) async {
    await seedRecoveryOwner(sql, id);
    final owner = timerOwner;
    if (owner == null) return;
    if (owner != id) await seedRecoveryOwner(sql, owner, select: false);
    await sql.write(
      'INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES(?,?,?,?,?,?,?,?)',
      ['task', owner, 'Synthetic task', 1, 5, 'medium', 'pending', 4],
      {'tasks'},
    );
    final started = recoveryTestClock.millisecondsSinceEpoch - 3000;
    await sql.write(
      'INSERT INTO time_sessions VALUES(?,?,?,?,?,?,?,?)',
      ['running', owner, 'task', null, null, 'running', 'timer', started],
      {'time_sessions'},
    );
    await sql.write(
      'INSERT INTO time_segments VALUES(?,?,?,?,?)',
      ['open', owner, 'running', started, null],
      {'time_segments'},
    );
  }

  /// Removes only the fixture's directory once the normal graph drains.
  Future<void> close(WidgetTester tester) async {
    if (workspaceGraph.value != null) {
      await tester.pumpWidget(const SizedBox.shrink());
      var done = false;
      final shutdown = sl.reset().whenComplete(() => done = true);
      await _wait(tester, () => done);
      await shutdown;
    }
    await tester.runAsync(() => _directory.delete(recursive: true));
  }
}

/// Holds publication after the engine has captured and encrypted a snapshot.
final class _WaitingOutput implements RecoveryOutput {
  /// Releases the simulated native acknowledgement.
  final _reply = Completer<void>();

  /// Indicates that the encrypted snapshot reached the output boundary.
  bool reachedPicker = false;

  /// Allows the synthetic verified write to complete, including on teardown.
  void finish() {
    if (!_reply.isCompleted) _reply.complete();
  }

  /// Holds the closed snapshot until the test permits verified publication.
  @override
  Future<RecoveryStatus> publish(
    Uint8List encrypted,
    RecoveryCancellation cancellation,
  ) async {
    reachedPicker = true;
    await _reply.future;
    return RecoveryStatus.exported;
  }
}

/// Snapshot-only fixture workspace for generating a synthetic unselected source.
final class _Source implements RecoveryWorkspace {
  /// Uses the disposable in-memory source store.
  _Source(this.storage);

  /// Read and validate this source through the ordinary export engine.
  @override
  final SqlStore storage;

  /// Test-owned lifetime identity with no concurrent commands.
  @override
  final Object lifetime = Object();

  /// Allows a synthetic snapshot without opening a native installation.
  @override
  bool get recoverySupported => true;

  /// Export never enters maintenance.
  @override
  Future<RecoveryMaintenance?> acquire(Object expectedLifetime) async => null;

  /// Export has no device reminder effects.
  @override
  Future<bool> reconcileReminders() async => true;
}

/// Retains real transaction evidence while simulating a gated graph and
/// temporarily unavailable reopen boundary. No platform database is affected.
final class _ResolutionWorkspace
    implements RecoveryWorkspace, RecoveryMaintenance {
  /// Injects the disposable [storage] and whether reopen is currently possible.
  _ResolutionWorkspace(this.storage, {required this.allowReopen});

  /// Transactional storage used by both engine and maintenance.
  @override
  final SqlStore storage;

  /// The single review lifetime for this fixture.
  @override
  final Object lifetime = Object();

  /// Changes only when the test makes the simulated reopen available again.
  bool allowReopen;

  /// Represents whether route exposure is suspended.
  bool gated = false;

  /// Exposes the fixture to the same recovery engine used by the app.
  @override
  bool get recoverySupported => true;

  /// Admits the exact lifetime only.
  @override
  Future<RecoveryMaintenance?> acquire(Object expectedLifetime) async =>
      identical(lifetime, expectedLifetime) && !gated ? this : null;

  /// Closes route exposure before the transaction.
  @override
  Future<void> revoke() async => gated = true;

  /// Fails reopening until the test explicitly restores availability.
  @override
  Future<void> reopen() async {
    if (!allowReopen) throw StateError('PRIVATE reopen failure');
  }

  /// Reopens route exposure after original or replacement data is verified.
  @override
  Future<void> release() async => gated = false;

  /// No device effects are required for these fixture profiles.
  @override
  Future<bool> reconcileReminders() async => true;
}
