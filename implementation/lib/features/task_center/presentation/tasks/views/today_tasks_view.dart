import 'package:flutter/material.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

/// Shows today's tasks — one of three filters (Running/Today/All) planned
/// as nested tabs under the Tasks branch. This view currently renders the
/// "Today" filter as a flat placeholder; the inner tab structure gets
/// added once the Tasks BLoC and filtering logic are built.
class TodayTasksView extends StatelessWidget {
  const TodayTasksView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainTabAppBar(title: 'Tasks'),
      body: const Center(child: Text('Today\'s tasks — placeholder')),
    );
  }
}
