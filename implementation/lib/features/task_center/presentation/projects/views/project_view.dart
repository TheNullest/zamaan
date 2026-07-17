import 'package:flutter/material.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

/// Lists all Projects — each a container grouping multiple Tasks.
class ProjectsView extends StatelessWidget {
  const ProjectsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainTabAppBar(title: 'Projects'),
      body: const Center(child: Text('Projects — placeholder')),
    );
  }
}
