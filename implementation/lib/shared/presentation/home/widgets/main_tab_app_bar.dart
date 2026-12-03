// Shared main tab app bar utilities limited to the explicit operations below; no remote or
// persistence workflow is implied.
//
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

/// Shared AppBar used by every top-level tab (Tasks, Projects, Calendar,
/// History, Reports). Keeps the Settings action consistent everywhere,
/// per the earlier decision: Settings is reached via a title-bar button,
/// not a 6th bottom-nav destination.
class MainTabAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates MainTabAppBar from its explicit dependencies and values.
  ///
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [key]: Optional Flutter widget identity.
  const MainTabAppBar({required this.title, super.key});

  /// Human-readable name validated by the owning workflow/repository.
  final String title;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      actionsPadding: EdgeInsets.symmetric(horizontal: 10),
      actions: [
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Settings',
          onPressed: () => context.push(RoutePaths.settings),
        ),
      ],
    );
  }

  /// Standard toolbar height advertised to the containing Scaffold.
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
