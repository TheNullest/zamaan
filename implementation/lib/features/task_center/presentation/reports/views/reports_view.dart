import 'package:flutter/material.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

/// Reports view — aggregated analytics (Goal progress, time spent, etc.).
/// No dedicated entity backs this; it will compute from existing data
/// (TaskActivity + Goal + Task) once built — expect this to be the most
/// effort-heavy of the five tabs.
class ReportsView extends StatelessWidget {
  const ReportsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainTabAppBar(title: 'Reports'),
      body: const Center(child: Text('Reports — placeholder')),
    );
  }
}
