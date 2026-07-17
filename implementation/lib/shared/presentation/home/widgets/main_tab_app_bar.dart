import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/navigation/route_paths.dart';

/// Shared AppBar used by every top-level tab (Tasks, Projects, Calendar,
/// History, Reports). Keeps the Settings action consistent everywhere,
/// per the earlier decision: Settings is reached via a title-bar button,
/// not a 6th bottom-nav destination.
class MainTabAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MainTabAppBar({required this.title, super.key});

  final String title;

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

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
