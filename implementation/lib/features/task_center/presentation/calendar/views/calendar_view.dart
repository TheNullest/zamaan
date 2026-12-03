// Legacy calendar view placeholder; the planned workflow is not implemented here.
//
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

/// Calendar view — will visualize ScheduledOccurrence/DateRange/TimeRange
/// data once the scheduling presentation layer is built.
class CalendarView extends StatelessWidget {
  /// Creates CalendarView from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  const CalendarView({super.key});

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainTabAppBar(title: 'Calendar'),
      body: const Center(child: Text('Calendar — placeholder')),
    );
  }
}
