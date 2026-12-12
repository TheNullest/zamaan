// Flutter entry/startup loading and retry UI. Unreadable storage is never reset as an error
// workaround.
//
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/reminders/application/reminder_cubit.dart';
import 'package:zamaan/features/reminders/presentation/reminder_lifecycle.dart';
import 'package:zamaan/features/reminders/presentation/reminder_scope.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/core/di/init_dependencies.dart'
    show init, sl, workspaceGraph;

/// Initializes Flutter bindings and presents local startup/retry UI before exposing
/// application workflows.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ZamaanStartup(initialize: () => init()));
}

/// A storage failure must never trigger automatic reset or leave a blank window.
class ZamaanStartup extends StatefulWidget {
  /// Creates ZamaanStartup from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [initialize]: Injected initialization operation for startup/retry and failure tests.
  const ZamaanStartup({super.key, required this.initialize});

  /// Opens/validates storage before services are exposed; failure propagates to startup
  /// retry UI.
  final Future<void> Function() initialize;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<ZamaanStartup> createState() => _ZamaanStartupState();
}

/// Internal zamaan startup state helper confined to this component.
class _ZamaanStartupState extends State<ZamaanStartup> {
  /// Prevents opening concurrent editor dialogs while options load.
  late Future<bool> _opening = _open();

  /// Awaits storage initialization and converts failure to false for retry UI. Errors
  /// are caught here so failed retry futures do not escape the widget lifecycle.
  Future<bool> _open() async {
    try {
      await widget.initialize();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Exposes routed workflows and reminder recovery only after local storage opens.
  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _opening,
    builder: (context, result) {
      if (result.connectionState == ConnectionState.done &&
          result.data == true) {
        return ValueListenableBuilder<GetIt?>(
          valueListenable: workspaceGraph,
          builder: (_, services, _) {
            if (services == null) {
              return const MaterialApp(home: SizedBox.shrink());
            }
            return ReminderLifecycle(
              key: ObjectKey(services),
              cubit: services<ReminderCubit>(),
              child: MyApp(services: services),
            );
          },
        );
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

/// Exposes the profile presentation preference above all routed views. Theme
/// follows platform brightness independently of the selected display mode.
class MyApp extends StatelessWidget {
  /// Creates MyApp from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [services] binds all routed builders to one hydrated workspace.
  const MyApp({super.key, this.services});

  /// Captured registry supplied by startup. Direct widget tests may omit it.
  final GetIt? services;

  /// Provides routed editors with localized Material controls, display mode and
  /// the shared reminder dependencies. Routes own their drafts and commands.
  @override
  Widget build(BuildContext context) {
    final workspace = services ?? sl;
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Zamaan',
      routerConfig: workspace<GoRouter>(),
      theme: ZamaanDesign.light,
      darkTheme: ZamaanDesign.dark,
      supportedLocales: const [Locale('en'), Locale('fa')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => ReminderScope(
        repository: workspace<ReminderManagement>(),
        worker: workspace<ReminderCubit>(),
        resolver: workspace<ScheduleTemporalResolver>(),
        identity: workspace<CurrentUserProvider>(),
        child: DisplayModeScope(
          preferences: workspace<DisplayPreferences>(),
          child: child!,
        ),
      ),
    );
  }
}
