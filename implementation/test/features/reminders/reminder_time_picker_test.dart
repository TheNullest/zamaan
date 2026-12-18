import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/reminders/domain/reminder_intent.dart';
import 'package:zamaan/features/reminders/presentation/reminder_definitions.dart';
import 'package:zamaan/features/reminders/presentation/reminder_text.dart';
import 'package:zamaan/features/task_center/data/timezone/iana_schedule_timezones.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';

/// Exercises the real reminder editor with local-only drafts and no device I/O.
void main() {
  for (final (language, direction, use24Hour, hour) in [
    ('en', TextDirection.ltr, false, '10'),
    ('fa', TextDirection.rtl, true, '18'),
  ]) {
    testWidgets(
      'reminder time entry survives a compact IME viewport ($language)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 540);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetViewInsets);
        List<ReminderDefinition>? draft;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('fa')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: ThemeData(useMaterial3: true),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                alwaysUse24HourFormat: use24Hour,
                textScaler: const TextScaler.linear(0.81),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: ReminderDefinitions(
                shape: ScheduleShape.date,
                definitions: const [],
                resolver: const ScheduleTemporalResolver(
                  timezones: IanaScheduleTimezones(),
                  deviceTimezoneId: null,
                ),
                onChanged: (value) => draft = value,
              ),
            ),
          ),
        );
        final editor = tester.element(find.byType(ReminderDefinitions));
        final labels = MaterialLocalizations.of(editor);
        await tester.tap(find.text(ReminderText.add.of(editor)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(ReminderText.chooseTime.of(editor)));
        await tester.pumpAndSettle();
        final picker = find.byType(TimePickerDialog);
        final textMode = find.byTooltip(labels.inputTimeModeButtonLabel);
        final dialMode = find.byTooltip(labels.dialModeButtonLabel);
        await tester.tap(textMode);
        // Combine the phone's reduced text scale with a 200 dp IME viewport.
        tester.view.viewInsets = const FakeViewPadding(bottom: 340);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(Directionality.of(tester.element(picker)), direction);
        final fields = find.descendant(
          of: picker,
          matching: find.byType(TextField),
        );
        expect(fields, findsNWidgets(2));
        await tester.ensureVisible(dialMode);
        await tester.pumpAndSettle();
        await tester.tap(dialMode);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(textMode, findsOneWidget);

        await tester.tap(textMode);
        tester.view.viewInsets = const FakeViewPadding(bottom: 340);
        await tester.pumpAndSettle();
        await tester.enterText(fields.first, hour);
        await tester.enterText(fields.last, '07');
        final confirm = find.descendant(
          of: picker,
          matching: find.text(labels.okButtonLabel),
        );
        await tester.ensureVisible(confirm);
        await tester.pumpAndSettle();
        await tester.tap(confirm);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(picker, findsNothing);
        await tester.enterText(
          find.widgetWithText(TextField, ReminderText.timezone.of(editor)),
          'UTC',
        );
        await tester.tap(find.text(ReminderText.apply.of(editor)));
        await tester.pumpAndSettle();
        expect(draft?.single.minutes, int.parse(hour) * 60 + 7);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
