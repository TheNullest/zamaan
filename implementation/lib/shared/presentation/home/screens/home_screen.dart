// Persistent tab shell and animated task-creation action; owns its animation controller.
//
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/home/widgets/nav_bar_item.dart';
import 'package:zamaan/shared/presentation/navigation/tab_config.dart';

/// Persistent tab shell and animated task-creation action; owns its animation
/// controller.
class HomeScreen extends StatefulWidget {
  /// Creates HomeScreen from its explicit dependencies and values.
  ///
  /// [navigationShell]: Router-owned persistent branches/current branch.
  /// [tabs]: Navigation metadata from the same graph as [navigationShell].
  /// [key]: Optional Flutter widget identity.
  const HomeScreen({
    required this.navigationShell,
    required this.tabs,
    super.key,
  });

  /// Router-owned persistent branches/current branch.
  final StatefulNavigationShell navigationShell;

  /// Branches in router order for this workspace.
  final List<TabConfig> tabs;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Internal home screen state view lifecycle/draft state; resources are released on
/// disposal.
class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  /// View-owned animation/ticker state, released on disposal.
  late final AnimationController _fabController;

  /// Initializes view-owned resources once; disposal releases them.
  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  /// Animates and navigates to task creation; no task is persisted by navigation.
  void _onAddPressed() {
    // Toggle animation
    _fabController.forward().then((_) => _fabController.reverse());
    context.push(RoutePaths.taskForm);
    // TODO: Open creation flow based on current tab
  }

  /// Renders the persistent shell with bounded navigation slots. Preserve
  /// full destinations and accommodate larger accessibility text without
  /// allowing intrinsic label widths to overflow the compact navigation row.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final extraLabelHeight = MediaQuery.textScalerOf(context).scale(11) - 11;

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
                top: BorderSide(
                  color: colorScheme.primary.withValues(alpha: 0.1),
                  width: 1,
                ),
              ),
            ),
            child: BottomAppBar(
              shape: const CircularNotchedRectangle(),
              notchMargin: 8,
              color: Colors.transparent,
              elevation: 0,
              // Retain the original height at ordinary text sizes. Add room
              // for a scaled single-line label instead of clipping it vertically.
              height:
                  80.0 + (extraLabelHeight > 0 ? extraLabelHeight * 1.5 : 0.0),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: widget.tabs.asMap().entries.map((entry) {
                  final index = entry.key;
                  final destination = entry.value.details;
                  // Every destination receives a bounded equal-width slot.
                  // Center preserves compact intrinsic highlights on wide screens.
                  return Expanded(
                    child: Center(
                      child: NavBarItem(
                        // Route identity remains stable when display labels change.
                        key: ValueKey(('home-nav', entry.value.path)),
                        destination: destination,
                        isSelected:
                            widget.navigationShell.currentIndex == index,
                        onTap: () => widget.navigationShell.goBranch(index),
                      ),
                    ),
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
