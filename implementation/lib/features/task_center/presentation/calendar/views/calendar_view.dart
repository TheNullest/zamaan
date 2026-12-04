import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

import '../../../domain/entities/schedule/recurrence_rule.dart';
import '../calendar_cubit.dart';
import '../calendar_navigation.dart';

/// Minimal E1 query host shared by both display modes, not the E2 calendar.
final class CalendarView extends StatefulWidget {
  /// [createCubit] provides one owned workflow per mounted router branch.
  const CalendarView({super.key, required this.createCubit});

  /// Factory supplied by the navigation composition boundary.
  final CalendarCubit Function() createCubit;

  /// Creates the route's lifecycle owner.
  @override
  State<CalendarView> createState() => _CalendarViewState();
}

/// Keeps navigation responsive while the worker materializes the selected day.
final class _CalendarViewState extends State<CalendarView> {
  /// Lazily created for this branch and closed on unmount.
  late final CalendarCubit cubit = widget.createCubit();

  /// Rechecks follow-device placement after returning to the app.
  late final AppLifecycleListener lifecycle;

  /// Registers a resume trigger without polling the device or database.
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: cubit.refresh);
  }

  /// Detaches platform notifications before invalidating outstanding work.
  @override
  void dispose() {
    lifecycle.dispose();
    unawaited(cubit.close());
    super.dispose();
  }

  /// Exposes the current window and actual committed count, not preview rows.
  @override
  Widget build(BuildContext context) {
    final nav = cubit.navigation;
    return Scaffold(
      appBar: const MainTabAppBar(title: 'Calendar'),
      body: ListenableBuilder(
        listenable: nav,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(nav.selected.coordinate),
            Wrap(
              children: [
                IconButton(
                  tooltip: 'Previous day',
                  onPressed: nav.day > nav.calendar.firstDayNumber ? () => nav.navigate(-1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                TextButton(onPressed: nav.today, child: const Text('Today')),
                IconButton(
                  tooltip: 'Next day',
                  onPressed: nav.day < nav.calendar.lastDayNumber ? () => nav.navigate(1) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
                DropdownButton<ScheduleCalendar>(
                  value: nav.calendar,
                  items: [
                    for (final c in ScheduleCalendar.values)
                      DropdownMenuItem(
                        value: c,
                        enabled: nav.day >= c.firstDayNumber && nav.day <= c.lastDayNumber,
                        child: Text(c.name),
                      ),
                  ],
                  onChanged: nav.busy
                      ? null
                      : (c) {
                          if (c != null) unawaited(nav.display(c, nav.page));
                        },
                ),
                DropdownButton<CalendarPage>(
                  value: nav.page,
                  items: [
                    for (final p in CalendarPage.values)
                      DropdownMenuItem(value: p, child: Text(p.name)),
                  ],
                  onChanged: nav.busy
                      ? null
                      : (p) {
                          if (p != null) unawaited(nav.display(nav.calendar, p));
                        },
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: cubit.refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (nav.preferenceError case final error?) Text(error),
            BlocBuilder<CalendarCubit, CalendarResult>(
              bloc: cubit,
              builder: (context, state) => switch (state) {
                CalendarLoading() => const LinearProgressIndicator(),
                CalendarFailure(:final message) => Text(message),
                CalendarRows(:final rows) => Text(
                  rows.isEmpty ? 'No occurrences' : 'Occurrences: ${rows.length}',
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
