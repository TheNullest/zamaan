import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/features/auth/presentation/screens/local_profile_screen.dart';
import 'package:zamaan/features/recovery/recovery_entry.dart';
import 'package:zamaan/features/recovery/recovery_text.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/presentation/calendar/calendar_navigation.dart'
    show CalendarNavigation;

/// Stable synthetic identity used only for the settings presentation contract.
final class _Identity implements CurrentUserProvider {
  /// Initially selected profile, never written to a real installation.
  @override
  UserEntity? currentUser = UserEntity.createLocal(displayName: 'Owner');

  /// Post-selection notifications owned by the test fixture.
  final changes = StreamController<UserEntity?>.broadcast(sync: true);

  /// Returns the selected local identity.
  @override
  String get userId => currentUser?.id ?? '';

  /// This fixture has no online account.
  @override
  bool get isRegistered => false;

  /// Supplies selection changes to the real preference notifier.
  @override
  Stream<UserEntity?> get userChanges => changes.stream;

  /// No real database bootstrap is needed for this fixture.
  @override
  Future<void> load() async {}

  /// Updates the selected synthetic profile.
  @override
  Future<void> setCurrentUser(UserEntity? user) async {
    currentUser = user;
    changes.add(user);
  }
}

/// This settings interaction must not persist a profile; the existing routed
/// smoke test separately exercises successful profile persistence through Drift.
final class _NoProfileWrites implements UserRepository {
  /// Unexpected repository operations fail instead of passing silently.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Synthetic preference adapter, including explicit write failure injection.
final class _Storage implements FlutterSecureStorageWrapper {
  /// Stores profile-local values without reaching platform services.
  final values = <String, String>{};

  /// Rejects writes before changing the committed preference.
  bool reject = false;

  /// Optional write gate to simulate a plugin completion after profile changes.
  Completer<void>? writeGate;

  /// Reads the currently saved value.
  @override
  Future<String?> read(String key) async => values[key];

  /// Commits a value or raises the injected failure.
  @override
  Future<void> write({required String key, required String value}) async {
    if (reject) throw StateError('Test storage failure.');
    final gate = writeGate;
    if (gate != null) await gate.future;
    values[key] = value;
  }
}

/// Releases the editor focus before centering the actual interactive label.
/// Otherwise the focused field can request another scroll after ensureVisible.
Future<void> _tap(WidgetTester tester, Finder target) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  expect(target, findsOneWidget);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target.hitTestable());
  await tester.pumpAndSettle();
}

/// Exercises real profile preference state and the redesigned route without
/// live accounts, native recovery operations or workstation storage.
void main() {
  // Existing calendar keys are read unchanged; both projection hosts observe
  // one committed pair without losing their independent civil selections.
  test(
    'regional preferences share legacy calendar and isolate profile writes',
    () async {
      final identity = _Identity();
      final storage = _Storage();
      final first = identity.currentUser!;
      final second = UserEntity.createLocal(displayName: 'Second');
      storage.values['calendar-display.v1.${first.id}'] = 'jalali/week';
      final regional = RegionalPreferences(storage, identity);
      final nav = CalendarNavigation(
        storage,
        identity,
        () => DateTime(2026, 12, 16),
        regional: regional,
      );
      final agenda = CalendarNavigation(
        storage,
        identity,
        () => DateTime(2026, 12, 16),
        regional: regional,
        initialSpan: 1,
      );
      addTearDown(() async {
        nav.dispose();
        agenda.dispose();
        regional.dispose();
        await identity.changes.close();
      });
      // Await the initial microtask-driven storage reads in the synthetic adapter.
      await Future<void>.delayed(Duration.zero);
      expect(regional.language, WorkspaceLanguage.system);
      expect(nav.calendar, ScheduleCalendar.jalali);
      expect(nav.page, CalendarPage.week);
      expect(agenda.calendar, ScheduleCalendar.jalali);
      final day = nav.day;
      await regional.setLanguage(WorkspaceLanguage.english);
      expect(regional.language, WorkspaceLanguage.english);
      expect(nav.calendar, ScheduleCalendar.jalali);
      await nav.display(ScheduleCalendar.gregorian, CalendarPage.day);
      expect(regional.calendar, ScheduleCalendar.gregorian);
      expect(agenda.calendar, ScheduleCalendar.gregorian);
      expect(nav.day, day);
      expect(agenda.span, 1);
      storage.reject = true;
      await regional.setCalendar(ScheduleCalendar.jalali);
      expect(regional.failed, isTrue);
      expect(regional.calendar, ScheduleCalendar.gregorian);
      storage.reject = false;
      // An admitted old-owner write is namespaced. An immediate return waits
      // for the pending write instead of racing it with a stale reload.
      final gate = Completer<void>();
      storage.writeGate = gate;
      final pending = regional.setLanguage(WorkspaceLanguage.persian);
      await Future<void>.delayed(Duration.zero);
      await identity.setCurrentUser(second);
      expect(regional.language, WorkspaceLanguage.system);
      expect(regional.calendar, ScheduleCalendar.gregorian);
      await identity.setCurrentUser(first);
      gate.complete();
      await pending;
      await Future<void>.delayed(Duration.zero);
      expect(regional.language, WorkspaceLanguage.persian);
      expect(regional.page, CalendarPage.day);
      expect(storage.values['language-display.v1.${second.id}'], isNull);
      expect(storage.values['language-display.v1.${first.id}'], 'persian');
      await identity.setCurrentUser(second);
      await Future<void>.delayed(Duration.zero);
      expect(regional.language, WorkspaceLanguage.system);
      expect(regional.page, CalendarPage.calendar);
    },
  );

  testWidgets(
    'settings preserves a Persian draft and committed mode through resize and failure',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(340, 650);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final identity = _Identity();
      final storage = _Storage();
      final preferences = DisplayPreferences(storage, identity);
      var recoveryOpens = 0;
      try {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('fa'),
            supportedLocales: const [Locale('en'), Locale('fa')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: ZamaanDesign.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(1.3)),
              child: child!,
            ),
            home: RecoveryEntry(
              open: ({required bool fresh}) {
                expect(fresh, isFalse);
                recoveryOpens++;
              },
              child: DisplayModeScope(
                preferences: preferences,
                child: LocalProfileScreen(
                  repository: _NoProfileWrites(),
                  identity: identity,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final name = find.byKey(const ValueKey('profile-name'));
        expect(Directionality.of(tester.element(name)), TextDirection.rtl);
        await tester.enterText(name, 'پیش‌نویس');
        final advanced = find.byKey(const ValueKey('settings-mode-advanced'));
        final simple = find.byKey(const ValueKey('settings-mode-simple'));
        expect(
          find.byKey(const ValueKey('settings-wide-layout')),
          findsNothing,
        );
        // Tap the chip's painted label rather than its outer padded render box.
        final advancedLabel = find.descendant(
          of: advanced,
          matching: find.text('حالت پیشرفته'),
        );
        final simpleLabel = find.descendant(
          of: simple,
          matching: find.text('حالت ساده'),
        );
        await _tap(tester, advancedLabel);
        expect(preferences.mode, DisplayMode.advanced);
        expect(storage.values.values.single, 'advanced');
        storage.reject = true;
        await _tap(tester, simpleLabel);
        expect(preferences.mode, DisplayMode.advanced);
        expect(tester.widget<ChoiceChip>(advanced).selected, isTrue);
        expect(
          find.text('بارگذاری یا ذخیرهٔ حالت نمایش ممکن نبود.'),
          findsOneWidget,
        );
        storage.reject = false;
        await _tap(tester, simpleLabel);
        expect(preferences.mode, DisplayMode.simple);
        expect(storage.values.values.single, 'simple');
        tester.view.physicalSize = const Size(1440, 900);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('settings-wide-layout')),
          findsOneWidget,
        );
        expect(tester.widget<TextField>(name).controller!.text, 'پیش‌نویس');
        expect(identity.currentUser!.displayName, 'Owner');
        expect(recoveryOpens, 0);
        await _tap(tester, find.text(RecoveryText.title.persian));
        expect(recoveryOpens, 1);
        tester.view.physicalSize = const Size(340, 650);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('settings-wide-layout')),
          findsNothing,
        );
        await tester.ensureVisible(name);
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(name).controller!.text, 'پیش‌نویس');
        await tester.enterText(name, ' ');
        await _tap(tester, find.byKey(const ValueKey('settings-save-profile')));
        expect(find.text('نام نمایشی الزامی است.'), findsOneWidget);
        expect(identity.currentUser!.displayName, 'Owner');
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        preferences.dispose();
        await identity.changes.close();
      }
    },
  );
}
