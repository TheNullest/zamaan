import 'package:material_ui/material_ui.dart';
import 'package:zamaan/core/di/init_dependencies.imports.dart' show init;
import 'package:zamaan/shared/presentation/navigation/router.dart'
    show appRouter;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ZamaanStartup(initialize: () => init()));
}

/// A storage failure must never trigger automatic reset or leave a blank window.
class ZamaanStartup extends StatefulWidget {
  const ZamaanStartup({super.key, required this.initialize});
  final Future<void> Function() initialize;
  @override
  State<ZamaanStartup> createState() => _ZamaanStartupState();
}

class _ZamaanStartupState extends State<ZamaanStartup> {
  late Future<bool> _opening = _open();

  Future<bool> _open() async {
    try {
      await widget.initialize();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _opening,
    builder: (context, result) {
      if (result.connectionState == ConnectionState.done &&
          result.data == true) {
        return const MyApp();
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child:
                result.connectionState == ConnectionState.done &&
                    result.data == false
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Unable to open local storage. Your data has not been reset.',
                      ),
                      FilledButton(
                        onPressed: () => setState(() {
                          _opening = _open();
                        }),
                        child: const Text('Retry'),
                      ),
                    ],
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Zamaan',
      routerConfig: appRouter,
      theme: ThemeData.from(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
    );
  }
}
