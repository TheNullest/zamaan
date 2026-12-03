// Legacy project view placeholder; the planned workflow is not implemented here.
//
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

/// Lists all Projects — each a container grouping multiple Tasks.
class ProjectsView extends StatelessWidget {
  /// Creates ProjectsView from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  const ProjectsView({super.key});

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainTabAppBar(title: 'Projects'),
      body: const Center(child: Text('Projects — placeholder')),
    );
  }
}
