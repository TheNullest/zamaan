import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/home/screens/home_screen.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';
import 'package:zamaan/shared/presentation/home/widgets/nav_bar_item.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/navigation/tab_config.dart';

/// Test the real shell with isolated indexed branches. No databases, platform
/// services or user records are created; existing app tests cover composition.
void main() {
  testWidgets('phone destinations remain visible, bounded and actionable', (
    tester,
  ) async {
    _viewport(tester, const Size(320, 720));
    final router = _router();
    try {
      await _mount(tester, router, scale: 1.65);
      final bar = find.byKey(const ValueKey('home-bottom-navigation'));
      expect(bar, findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
      final bounds = tester.getRect(bar);
      for (final (path, label) in _destinations) {
        final item = _destination(path);
        expect(item, findsOneWidget);
        expect(tester.widget<NavBarItem>(item).destination.label, label);
        expect(
          find.descendant(of: item, matching: find.text(label)),
          findsOneWidget,
        );
        expect(item.hitTestable(), findsOneWidget);
        final rect = tester.getRect(item);
        expect(rect.width, greaterThanOrEqualTo(48));
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.left, greaterThanOrEqualTo(bounds.left));
        expect(rect.right, lessThanOrEqualTo(bounds.right));
        expect(rect.top, greaterThanOrEqualTo(bounds.top));
        expect(rect.bottom, lessThanOrEqualTo(bounds.bottom));
        await tester.tap(item);
        await tester.pumpAndSettle();
        expect(
          tester.widget<NavBarItem>(_destination(path)).isSelected,
          isTrue,
        );
        expect(find.byKey(ValueKey('page:$path')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('toolbar-settings')).hitTestable(),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('home-settings')), findsNothing);
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.byKey(const ValueKey('home-new-task')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('create-page')), findsOneWidget);
    } finally {
      await _dispose(tester, router);
    }
  });

  testWidgets('desktop keyboard shortcut opens task creation from Calendar', (
    tester,
  ) async {
    _viewport(tester, const Size(1280, 800));
    final router = _router();
    try {
      await _mount(tester, router);
      await tester.tap(_destination(RoutePaths.calendar));
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('create-page')), findsOneWidget);
    } finally {
      await _dispose(tester, router);
    }
  });

  testWidgets('large compact labels share spare width without clipping', (
    tester,
  ) async {
    // The test font is wider than the Android font. Choose a compact width
    // that fits the combined labels but clips Calendar in five equal slots.
    _viewport(tester, const Size(664, 720));
    final router = _router();
    try {
      await _mount(tester, router, scale: 1.5);
      final initialBounds = {
        for (final (path, _) in _destinations)
          path: tester.getRect(_destination(path)),
      };
      final calendar = _destination(RoutePaths.calendar);
      await tester.tap(calendar);
      await tester.pumpAndSettle();

      for (final (path, label) in _destinations) {
        final item = _destination(path);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: item, matching: find.text(label)),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
        expect(tester.getSize(item).width, greaterThanOrEqualTo(48));
        // The bolder selected label must fit without moving touch targets.
        expect(tester.getRect(item), initialBounds[path], reason: label);
      }
      expect(tester.widget<NavBarItem>(calendar).isSelected, isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      await _dispose(tester, router);
    }
  });

  testWidgets('resizing and branch switches retain drafts and route identity', (
    tester,
  ) async {
    _viewport(tester, const Size(390, 844));
    final router = _router();
    try {
      await _mount(tester, router);
      final draft = find.byKey(const ValueKey('branch-draft'));
      await tester.enterText(draft, 'Unsaved text');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(_destination(RoutePaths.calendar));
      await tester.pumpAndSettle();

      // Real indexed navigation stays mounted as only the chrome changes.
      tester.view.physicalSize = const Size(1024, 800);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-rail')), findsOneWidget);
      expect(find.byKey(const ValueKey('toolbar-settings')), findsNothing);
      expect(
        find.byKey(const ValueKey('home-settings')).hitTestable(),
        findsOneWidget,
      );
      expect(find.byType(BottomAppBar), findsNothing);
      expect(
        tester.widget<NavBarItem>(_destination(RoutePaths.calendar)).isSelected,
        isTrue,
      );
      await tester.tap(_destination(RoutePaths.history));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('page:/history')), findsOneWidget);
      await tester.tap(_destination(RoutePaths.calendar));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-sidebar')), findsOneWidget);
      expect(find.byKey(const ValueKey('page:/calendar')), findsOneWidget);
      await tester.tap(_destination(RoutePaths.tasks));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Unsaved text',
      );
      // The short desktop window must retain access to secondary actions.
      tester.view.physicalSize = const Size(1440, 320);
      await tester.pumpAndSettle();
      final settings = find.byKey(const ValueKey('home-settings'));
      await tester.ensureVisible(settings);
      await tester.pumpAndSettle();
      await tester.tap(settings.hitTestable());
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('settings-page')), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(find.byType(BottomAppBar), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Unsaved text',
      );
      expect(
        tester.widget<NavBarItem>(_destination(RoutePaths.tasks)).isSelected,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    } finally {
      await _dispose(tester, router);
    }
  });

  testWidgets(
    'Persian shell mirrors side placement and keeps localized actions',
    (tester) async {
      _viewport(tester, const Size(1440, 900));
      final router = _router();
      try {
        await _mount(
          tester,
          router,
          locale: const Locale('fa'),
          scale: 1.5,
          light: true,
        );
        final sidebar = find.byKey(const ValueKey('home-sidebar'));
        expect(sidebar, findsOneWidget);
        expect(Directionality.of(tester.element(sidebar)), TextDirection.rtl);
        expect(tester.getRect(sidebar).right, 1440);
        expect(
          tester.getRect(find.byKey(const ValueKey('page:/tasks'))).right,
          lessThanOrEqualTo(tester.getRect(sidebar).left),
        );
        expect(
          tester
              .widget<NavBarItem>(_destination(RoutePaths.projects))
              .destination
              .label,
          'سازمان‌دهی',
        );
        await tester.tap(_destination(RoutePaths.reports));
        await tester.pumpAndSettle();
        final reports = _destination(RoutePaths.reports);
        expect(
          tester.widget<NavBarItem>(reports).isSelected,
          isTrue,
          reason: 'Reports must be the active branch after tapping its destination.',
        );
        final toolbar = find.widgetWithText(AppBar, 'گزارش‌ها');
        expect(
          toolbar,
          findsOneWidget,
          reason: 'The active toolbar must be localized.',
        );

        // Side navigation owns the only Settings action in a wide shell.
        final toolbarSettings = find.byKey(const ValueKey('toolbar-settings'));
        expect(toolbarSettings, findsNothing);

        // The sidebar owns an explicit Tooltip and a distinct accessible label.
        final settings = find.byKey(const ValueKey('home-settings'));
        expect(settings, findsOneWidget, reason: 'Sidebar Settings control.');
        expect(
          tester.widget<NavBarItem>(settings).destination.label,
          'تنظیمات',
        );
        final settingsTooltip = find.descendant(
          of: settings,
          matching: find.byType(Tooltip),
        );
        expect(
          settingsTooltip,
          findsOneWidget,
          reason: 'Explicit sidebar tooltip.',
        );
        expect(tester.widget<Tooltip>(settingsTooltip).message, 'تنظیمات');
        expect(settings.hitTestable(), findsOneWidget);
        await tester.tap(settings);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('settings-page')), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();

        final desktopCreate = find.byKey(const ValueKey('home-new-task'));
        expect(desktopCreate.hitTestable(), findsOneWidget);
        expect(
          find.descendant(of: desktopCreate, matching: find.text('ایجاد کار')),
          findsOneWidget,
        );
        await tester.tap(desktopCreate);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('create-page')), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
        expect(
          tester.widget<NavBarItem>(reports).isSelected,
          isTrue,
          reason: 'Returning from task creation must preserve Reports.',
        );
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('home-bottom-navigation')),
          findsOneWidget,
        );
        expect(
          tester.widget<NavBarItem>(reports).destination.label,
          'گزارش‌ها',
        );
        expect(tester.widget<NavBarItem>(reports).isSelected, isTrue);
        expect(settings, findsNothing);
        expect(toolbarSettings.hitTestable(), findsOneWidget);
        expect(tester.widget<IconButton>(toolbarSettings).tooltip, 'تنظیمات');
        await tester.tap(toolbarSettings);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('settings-page')), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
        expect(tester.widget<NavBarItem>(reports).isSelected, isTrue);
        final mobileCreate = find.byKey(const ValueKey('home-new-task'));
        expect(
          mobileCreate,
          findsOneWidget,
          reason: 'Compact New task control.',
        );
        expect(
          tester.widget<IconButton>(mobileCreate).tooltip,
          'کار جدید',
          reason: 'Persian compact New task tooltip.',
        );
        // The toolbar reserves space for creation above the workspace body.
        // A floating action could obscure occurrence or report controls.
        expect(
          find.ancestor(of: mobileCreate, matching: find.byType(AppBar)),
          findsOneWidget,
        );
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(mobileCreate.hitTestable(), findsOneWidget);
        await tester.tap(mobileCreate);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('create-page')), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
        expect(tester.widget<NavBarItem>(reports).isSelected, isTrue);
        expect(tester.takeException(), isNull);
      } finally {
        await _dispose(tester, router);
      }
    },
  );
}

/// Same branch identities and order as the production composition.
const _destinations = [
  (RoutePaths.tasks, 'Tasks'),
  (RoutePaths.projects, 'Organize'),
  (RoutePaths.calendar, 'Calendar'),
  (RoutePaths.history, 'History'),
  (RoutePaths.reports, 'Reports'),
];

/// Stable route-key lookup is independent of translated or truncated text.
Finder _destination(String path) => find.byKey(ValueKey(('home-nav', path)));

/// Set logical dimensions and restore the test view even on failure.
void _viewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Retain a true GoRouter indexed shell while substituting small synthetic
/// branch bodies. The tasks branch contains an editable unsaved draft.
GoRouter _router() {
  final tabs = [
    for (final (path, label) in _destinations)
      TabConfig(
        path: path,
        details: TabDetails(icon: Icons.circle_outlined, label: label),
        viewBuilder: (_) => Scaffold(
          key: ValueKey('page:$path'),
          appBar: MainTabAppBar(title: label),
          body: path == RoutePaths.tasks
              ? const TextField(key: ValueKey('branch-draft'))
              : Text('Body $label'),
        ),
      ),
  ];
  return GoRouter(
    initialLocation: RoutePaths.tasks,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) =>
            HomeScreen(navigationShell: shell, tabs: tabs),
        branches: [
          for (final tab in tabs)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  builder: (context, _) => tab.viewBuilder(context),
                ),
              ],
            ),
        ],
      ),
      GoRoute(
        path: RoutePaths.taskForm,
        builder: (_, _) => const Scaffold(key: ValueKey('create-page')),
      ),
      GoRoute(
        path: RoutePaths.settings,
        builder: (_, _) => const Scaffold(key: ValueKey('settings-page')),
      ),
    ],
  );
}

/// Mounts a supported app locale, actual design theme and test text scale.
Future<void> _mount(
  WidgetTester tester,
  GoRouter router, {
  Locale locale = const Locale('en'),
  double scale = 1,
  bool light = false,
}) async {
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('fa')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: light ? ZamaanDesign.light : ZamaanDesign.dark,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Remove widgets before disposing their router, avoiding stale listeners.
Future<void> _dispose(WidgetTester tester, GoRouter router) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  router.dispose();
}
