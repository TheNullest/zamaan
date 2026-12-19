import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/home/widgets/nav_bar_item.dart';
import 'package:zamaan/shared/presentation/home/widgets/settings_action_scope.dart';
import 'package:zamaan/shared/presentation/home/widgets/task_creation_scope.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/navigation/tab_config.dart';

/// Adaptive chrome for the existing indexed router. The router, not the shell,
/// owns branch selection, retained navigators and all application workflows.
class HomeScreen extends StatelessWidget {
  /// Uses [navigationShell] and [tabs] from the same router composition.
  const HomeScreen({
    required this.navigationShell,
    required this.tabs,
    this.timerStrip,
    super.key,
  });

  /// Router-owned persistent branches and current selection.
  final StatefulNavigationShell navigationShell;

  /// Destinations in the router's branch order.
  final List<TabConfig> tabs;

  /// Shared retained-session access, supplied by the workspace composition.
  final Widget? timerStrip;

  /// First width at which a side rail leaves a useful content viewport.
  static const railBreakpoint = 1000.0;

  /// First width at which labels can remain visible beside the workspace.
  static const sidebarBreakpoint = 1200.0;

  /// Keeps the same body ancestry at all widths. Changing the chrome must not
  /// remount the indexed navigator or restart its retained workflow owners.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scheme = Theme.of(context).colorScheme;
      final width = constraints.maxWidth;
      final layout = width >= sidebarBreakpoint
          ? NavItemLayout.horizontal
          : width >= railBreakpoint
          ? NavItemLayout.iconOnly
          : NavItemLayout.compact;
      final side = layout != NavItemLayout.compact;
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final sideWidth = !side
          ? 0.0
          : layout == NavItemLayout.horizontal
          ? (220 * scale.clamp(1.0, 1.2)).toDouble()
          : 80.0;
      final dashboard =
          tabs[navigationShell.currentIndex].path == RoutePaths.tasks;

      return CallbackShortcuts(
        bindings: {
          // Scope the shortcut to the shell so it cannot replace an editor's
          // open draft. Follow the platform's conventional command modifier.
          SingleActivator(
            LogicalKeyboardKey.keyN,
            control: Theme.of(context).platform != TargetPlatform.macOS,
            meta: Theme.of(context).platform == TargetPlatform.macOS,
          ): () =>
              context.push(RoutePaths.taskForm),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Always retain this slot and the Expanded child below. Only the
                // chrome changes when crossing a breakpoint; the shell stays put.
                SizedBox(
                  width: sideWidth,
                  child: side ? _sideNavigation(context, layout) : null,
                ),
                Expanded(
                  child: SettingsActionScope(
                    shellOwnsAction: side,
                    child: TaskCreationScope(
                      shellOwnsAction: side || !dashboard,
                      child: SafeArea(
                        bottom: false,
                        left: false,
                        right: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!dashboard) ?timerStrip,
                            Expanded(child: navigationShell),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: side ? null : _bottomNavigation(context),
            // Narrow Tasks owns its contextual action. Otherwise the shell owns
            // creation, and the dashboard observes the same decision above.
            floatingActionButton: side || dashboard
                ? null
                : FloatingActionButton(
                    heroTag: null,
                    key: const ValueKey('home-new-task'),
                    elevation: 0,
                    focusElevation: 0,
                    hoverElevation: 0,
                    highlightElevation: 0,
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    tooltip: _text(context, 'New task', 'کار جدید'),
                    onPressed: () => context.push(RoutePaths.taskForm),
                    child: const Icon(Icons.add),
                  ),
          ),
        ),
      );
    },
  );

  /// Lays out the bottom bar using the full width inside its horizontal insets.
  /// Shorter labels share unused space before longer labels need to ellipsize.
  Widget _bottomNavigation(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelHeight = MediaQuery.textScalerOf(context).scale(13.2);
    final extraHeight = labelHeight > 13.2 ? labelHeight - 13.2 : 0.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: BottomAppBar(
        key: const ValueKey('home-bottom-navigation'),
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 80 + extraHeight,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final widths = _compactDestinationWidths(
              context,
              constraints.maxWidth,
            );
            return Row(
              children: [
                for (final (index, tab) in tabs.indexed)
                  SizedBox(
                    width: widths[index],
                    child: _destination(
                      context,
                      index,
                      tab,
                      NavItemLayout.compact,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Returns compact slot widths in branch order within [availableWidth].
  /// Equal slots are retained when every label fits. Otherwise each branch
  /// first receives its touch target, then shares width according to label need.
  List<double> _compactDestinationWidths(
    BuildContext context,
    double availableWidth,
  ) {
    final equalWidth = availableWidth / tabs.length;
    final preferred = [
      for (final tab in tabs)
        NavBarItem.preferredCompactWidth(context, _label(context, tab)),
    ];
    const minimumTouchWidth = 48.0;
    if (equalWidth <= minimumTouchWidth ||
        preferred.every((width) => width <= equalWidth)) {
      return List.filled(tabs.length, equalWidth);
    }

    final requested = [
      for (final width in preferred) math.max(0.0, width - minimumTouchWidth),
    ];
    final totalRequested = requested.fold(0.0, (sum, width) => sum + width);
    final remaining = availableWidth - minimumTouchWidth * tabs.length;
    // Distribute any shortage across the text space, leaving the touch targets
    // intact. Extra space after every label fits is divided evenly.
    final ratio = math.min(1.0, remaining / totalRequested);
    final surplus = (remaining - totalRequested * ratio) / tabs.length;
    return [
      for (final width in requested)
        minimumTouchWidth + width * ratio + surplus,
    ];
  }

  /// Side chrome uses a scrollable column so short desktop windows and large
  /// text still expose every destination, creation and Settings. Directional
  /// borders and the enclosing Row mirror placement in RTL.
  Widget _sideNavigation(BuildContext context, NavItemLayout layout) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final expanded = layout == NavItemLayout.horizontal;
    final actionLabel = _text(context, 'Create task', 'ایجاد کار');
    return DecoratedBox(
      key: ValueKey(expanded ? 'home-sidebar' : 'home-rail'),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: BorderDirectional(
          end: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        child: Material(
          color: Colors.transparent,
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: expanded ? 12 : 8,
              vertical: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: expanded
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.schedule, size: 28),
                    if (expanded) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _text(context, 'Zamaan', 'زمان'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                Tooltip(
                  message: actionLabel,
                  excludeFromSemantics: true,
                  child: Semantics(
                    label: expanded ? null : actionLabel,
                    child: FilledButton(
                      key: const ValueKey('home-new-task'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => context.push(RoutePaths.taskForm),
                      child: expanded
                          ? Row(
                              children: [
                                const Icon(Icons.add, size: 20),
                                const SizedBox(width: 8),
                                Expanded(child: Text(actionLabel, maxLines: 2)),
                              ],
                            )
                          : const Icon(Icons.add),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                if (expanded)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 12,
                      bottom: 8,
                    ),
                    child: Text(
                      _text(context, 'Workspace', 'فضای کار'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (final (index, tab) in tabs.indexed) ...[
                  _destination(context, index, tab, layout),
                  const SizedBox(height: 6),
                ],
                const SizedBox(height: 10),
                Divider(color: scheme.outlineVariant),
                const SizedBox(height: 8),
                // Side navigation is the sole Settings owner at these widths.
                // The toolbar uses the same localized label on compact hosts.
                NavBarItem(
                  key: const ValueKey('home-settings'),
                  destination: TabDetails(
                    icon: Icons.settings_outlined,
                    label: _text(context, 'Settings', 'تنظیمات'),
                  ),
                  tooltip: _text(context, 'Settings', 'تنظیمات'),
                  layout: layout,
                  isSelected: false,
                  onTap: () => context.push(RoutePaths.settings),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Stable route identity and the existing branch command are shared by all
  /// layouts; translated labels cannot change the selected branch.
  Widget _destination(
    BuildContext context,
    int index,
    TabConfig tab,
    NavItemLayout layout,
  ) => NavBarItem(
    key: ValueKey(('home-nav', tab.path)),
    destination: TabDetails(
      icon: tab.details.icon,
      label: _label(context, tab),
    ),
    layout: layout,
    isSelected: navigationShell.currentIndex == index,
    onTap: () => navigationShell.goBranch(index),
  );

  /// Localizes shell labels without altering route metadata or persisted modes.
  String _label(BuildContext context, TabConfig tab) =>
      _text(context, tab.details.label, switch (tab.path) {
        RoutePaths.tasks => 'کارها',
        RoutePaths.projects => 'سازمان‌دهی',
        RoutePaths.calendar => 'تقویم',
        RoutePaths.history => 'تاریخچه',
        RoutePaths.reports => 'گزارش‌ها',
        _ => tab.details.label,
      });

  /// Follows the application's existing English/Persian locale policy.
  String _text(BuildContext context, String english, String persian) =>
      Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
      ? persian
      : english;
}
