import 'package:flutter/material.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

/// Calendar view — will visualize ScheduledOccurrence/DateRange/TimeRange
/// data once the scheduling presentation layer is built.
class CalendarView extends StatelessWidget {
  const CalendarView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainTabAppBar(title: 'Calendar'),
      body: const Center(child: Text('Calendar — placeholder')),
    );
  }
}
