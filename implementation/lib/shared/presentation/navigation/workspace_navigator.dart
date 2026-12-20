import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Resolves the workspace navigator for a full-screen editor or activity route.
/// The workspace scopes sit above this navigator and below the outer startup
/// navigator, which owns installation recovery. Standalone editor hosts
/// without GoRouter use their own root navigator.
NavigatorState workspaceNavigator(BuildContext context) =>
    GoRouter.maybeOf(context)?.routerDelegate.navigatorKey.currentState ??
    Navigator.of(context, rootNavigator: true);
