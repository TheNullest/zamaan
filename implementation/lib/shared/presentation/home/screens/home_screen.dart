import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/home/models/nav_destination.dart';
import 'package:zamaan/shared/presentation/home/widgets/nav_bar_item.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _fabController;

  static const _destinations = [
    NavDestination(icon: Icons.check_circle_outline, label: 'Tasks'),
    NavDestination(icon: Icons.folder_outlined, label: 'Projects'),
    NavDestination(icon: Icons.calendar_today_outlined, label: 'Calendar'),
    NavDestination(icon: Icons.history, label: 'History'),
    NavDestination(icon: Icons.bar_chart_outlined, label: 'Reports'),
  ];

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  void _onAddPressed() {
    // Toggle animation
    _fabController.forward().then((_) => _fabController.reverse());
    context.go(RoutePaths.taskForm);
    // TODO: Open creation flow based on current tab
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      extendBody: true, // allows bottom bar to overlap content
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primary.withValues(alpha: 0.08),
              colorScheme.secondary.withValues(alpha: 0.05),
              colorScheme.surface,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: widget.navigationShell,
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _fabController,
        builder: (context, child) {
          return Transform.scale(
            scale: 1.0 + (_fabController.value * 0.15),
            child: Transform.rotate(
              angle: _fabController.value * 0.5,
              child: FloatingActionButton(
                onPressed: _onAddPressed,
                tooltip: 'Add new item',
                elevation: 6 + (_fabController.value * 4),
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                shape: const CircleBorder(),
                child: Icon(Icons.add, size: 28 + (_fabController.value * 4)),
              ),
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            decoration: BoxDecoration(
              color: colorScheme.surface.withValues(alpha: 0.7),
              border: Border(
                top: BorderSide(color: colorScheme.primary.withValues(alpha: 0.1), width: 1),
              ),
            ),
            child: BottomAppBar(
              shape: const CircularNotchedRectangle(),
              notchMargin: 8,
              color: Colors.transparent,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: _destinations.asMap().entries.map((entry) {
                  final index = entry.key;
                  final destination = entry.value;
                  return NavBarItem(
                    destination: destination,
                    isSelected: widget.navigationShell.currentIndex == index,
                    onTap: () => widget.navigationShell.goBranch(index),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
