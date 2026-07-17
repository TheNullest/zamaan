import 'package:flutter/material.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

/// History view — likely backed by TaskActivityEntity (work sessions) and/or
/// completed/archived tasks once that data source is wired up.
class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainTabAppBar(title: 'History'),
      body: const Center(child: Text('History — placeholder')),
    );
  }
}
