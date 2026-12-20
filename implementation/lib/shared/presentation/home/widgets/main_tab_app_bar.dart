import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/home/widgets/settings_action_scope.dart';
import 'package:zamaan/shared/presentation/home/widgets/task_creation_scope.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

/// Shared workspace toolbar with compact shortcuts for task creation and Settings.
class MainTabAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Presents [title] using the active locale; accepts already localized titles.
  const MainTabAppBar({required this.title, super.key});

  /// The branch-provided display title, never a route or persistence key.
  final String title;

  /// Localizes titles and places shell shortcuts alongside the compact title.
  /// Keeping creation in the toolbar leaves agenda and list actions unobstructed.
  @override
  Widget build(BuildContext context) {
    final persian = Localizations.maybeLocaleOf(context)?.languageCode == 'fa';
    final showToolbarActions = !SettingsActionScope.shellOwns(context);
    final heading = persian
        ? switch (title) {
            'Tasks' => 'کارها',
            'Projects' => 'پروژه‌ها',
            'Organize' => 'سازمان‌دهی',
            'Calendar' => 'تقویم',
            'Time history' => 'تاریخچهٔ زمان',
            'Reports' => 'گزارش‌ها',
            _ => title,
          }
        : title;
    return AppBar(
      title: Text(heading, maxLines: 1, overflow: TextOverflow.ellipsis),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 10),
      actions: [
        if (showToolbarActions && TaskCreationScope.shellOwns(context))
          IconButton(
            key: const ValueKey('home-new-task'),
            icon: const Icon(Icons.add),
            tooltip: persian ? 'کار جدید' : 'New task',
            onPressed: () => context.push(RoutePaths.taskForm),
          ),
        if (showToolbarActions)
          IconButton(
            key: const ValueKey('toolbar-settings'),
            icon: const Icon(Icons.settings_outlined),
            tooltip: persian ? 'تنظیمات' : 'Settings',
            onPressed: () => context.push(RoutePaths.settings),
          ),
      ],
    );
  }

  /// Standard toolbar height advertised to the containing Scaffold.
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
