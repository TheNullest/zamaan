import 'package:flutter/material.dart';
import 'package:zamaan/core/di/init_dependencies.imports.dart' show init;
import 'package:zamaan/core/presentation/router.dart' show appRouter;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await init();
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'zamaan',
        context: ErrorDescription('during dependency initialisation'),
      ),
    );
    runApp(StartupFailureApp(error: error));
    return;
  }
  runApp(const MyApp());
}

/// Shown when [init] fails, so a broken bootstrap is visible instead of the app
/// silently hanging on a blank screen.
class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zamaan',
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Zamaan could not start.'),
                const SizedBox(height: 12),
                Text('$error', textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Zamaan',
      routerConfig: appRouter,
      theme: ThemeData.from(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple)),
    );
  }
}
