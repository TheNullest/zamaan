// Flutter entry/startup loading and retry UI. Unreadable storage is never reset as an error
// workaround.
//
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/data/database/open_database.dart';
import 'package:zamaan/features/recovery/recovery_access.dart';
import 'package:zamaan/features/recovery/recovery_cubit.dart';
import 'package:zamaan/features/recovery/recovery_engine.dart';
import 'package:zamaan/features/recovery/recovery_entry.dart';
import 'package:zamaan/features/recovery/recovery_screen.dart';
import 'package:zamaan/features/recovery/recovery_text.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/reminders/application/reminder_cubit.dart';
import 'package:zamaan/features/reminders/presentation/reminder_lifecycle.dart';
import 'package:zamaan/features/reminders/presentation/reminder_scope.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';
import 'package:zamaan/core/di/init_dependencies.dart'
    show init, installationRecovery, sl, workspaceGraph;

/// Initializes Flutter bindings and presents local startup/retry UI before exposing
/// application workflows.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configuration = await RecoveryConfiguration.fromBuild();
  final slot = configuration.slot;
  runApp(
    ZamaanStartup(
      initialize: () => slot == null
          ? init()
          : init(
              installationOpener: () => openEvaluationInstallation(slot),
              preferenceStorage: RecoveryEvaluationPreferences(),
            ),
      access: configuration.access,
      recoveryFiles: configuration.files,
      recoveryEngine: () => installationRecovery,
    ),
  );
}

/// Startup shell and navigation owner outside every profile workspace.
class ZamaanStartup extends StatefulWidget {
  /// Creates ZamaanStartup from its explicit dependencies and values.
  ///
  /// [initialize] is the safe open/retry operation. [access] and [recoveryFiles]
  /// grant only explicitly enabled native recovery. [recoveryEngine] resolves
  /// the installation owner after storage has opened. [locale] can select a
  /// supported locale for isolated rendering and accessibility verification.
  const ZamaanStartup({
    super.key,
    required this.initialize,
    this.access = RecoveryAccess.productionGated,
    this.recoveryFiles,
    this.recoveryEngine,
    this.locale,
  });

  /// Opens/validates storage before services are exposed; failure propagates to startup
  /// retry UI.
  final Future<void> Function() initialize;

  /// Build/runtime decision independent of startup success.
  final RecoveryAccess access;

  /// A one-shot picker factory pair, absent on ordinary builds.
  final RecoveryFiles? recoveryFiles;

  /// Reads the current installation-level recovery capability.
  final RecoveryEngine? Function()? recoveryEngine;

  /// Optional locale override shared by startup and the workspace.
  final Locale? locale;

  /// Creates the owner of the navigation scene and safe open/retry future.
  @override
  State<ZamaanStartup> createState() => _ZamaanStartupState();
}

/// Retains the outer navigator and outcome owner across workspace replacement.
class _ZamaanStartupState extends State<ZamaanStartup> {
  /// One startup/retry operation controls access to the first workspace.
  late Future<bool> _opening = _open();

  /// Stops repeated Retry activations before the loading frame disables it.
  bool _openingInFlight = false;

  /// Recovery routes are pushed here, outside the profile-aware GoRouter.
  final _navigatorKey = GlobalKey<NavigatorState>();

  /// Prevents two entries before the first push has completed.
  bool _recoveryOpen = false;

  /// Opens a recovery scene only from the current authorized Settings or
  /// onboarding context. Captures the installation engine, never its registry.
  Future<void> _openRecovery({required bool fresh}) async {
    final navigator = _navigatorKey.currentState;
    final workspace = workspaceGraph.value;
    if (_recoveryOpen ||
        navigator == null ||
        workspace == null ||
        (workspace<CurrentUserProvider>().currentUser == null) != fresh) {
      return;
    }
    _recoveryOpen = true;
    final files = widget.recoveryFiles;
    final engine = widget.recoveryEngine?.call();
    final enabled =
        widget.access == RecoveryAccess.evaluation &&
        files != null &&
        engine?.available == true;
    final controller = enabled ? RecoveryCubit(engine!, files) : null;
    try {
      await navigator.push<void>(
        _RecoveryRoute(
          recovery: controller,
          builder: (_) => RecoveryScreen(
            access: enabled || widget.access != RecoveryAccess.evaluation
                ? widget.access
                : RecoveryAccess.unsupported,
            fresh: fresh,
            cubit: controller,
            timer: _currentTimer,
          ),
        ),
      );
    } finally {
      await controller?.close();
      _recoveryOpen = false;
    }
  }

  /// Resolves ordinary timer controls only on demand in the current graph.
  TimerCubit? _currentTimer() {
    final workspace = workspaceGraph.value;
    return workspace?.get<CurrentUserProvider>().currentUser == null
        ? null
        : workspace!.get<TimerCubit>();
  }

  /// Awaits storage initialization and converts failure to false for retry UI. Errors
  /// are caught here so failed retry futures do not escape the widget lifecycle.
  Future<bool> _open() async {
    _openingInFlight = true;
    try {
      await widget.initialize();
      return true;
    } catch (_) {
      return false;
    } finally {
      _openingInFlight = false;
    }
  }

  /// Opens the same installation once and hands the actual future to the shell.
  void _retry() {
    if (_openingInFlight) return;
    final opening = _open();
    setState(() {
      _opening = opening;
    });
  }

  /// Observes the same committed locale as the inner workspace. The outer
  /// navigator retains its identity during language changes and graph replacement.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<GetIt?>(
    valueListenable: workspaceGraph,
    builder: (context, services, _) => RegionalLocaleBuilder(
      preferences: services?.isRegistered<RegionalPreferences>() == true
          ? services!.get<RegionalPreferences>()
          : null,
      overrideLocale: widget.locale,
      builder: (context, locale) => _app(locale),
    ),
  );

  /// Renders the startup/recovery navigator with the effective locale; an
  /// unavailable profile or storage graph retains system locale resolution.
  Widget _app(Locale? locale) => MaterialApp(
    navigatorKey: _navigatorKey,
    debugShowCheckedModeBanner: false,
    title: 'Zamaan',
    theme: ZamaanDesign.light,
    darkTheme: ZamaanDesign.dark,
    locale: locale,
    supportedLocales: zamaanLocales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: FutureBuilder<bool>(
      future: _opening,
      builder: (context, result) {
        if (result.connectionState != ConnectionState.done) {
          return Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                semanticsLabel: RecoveryText.opening.inContext(context),
              ),
            ),
          );
        }
        if (result.data != true) {
          return _StorageUnavailable(access: widget.access, retry: _retry);
        }
        return ValueListenableBuilder<GetIt?>(
          valueListenable: workspaceGraph,
          builder: (context, services, _) {
            if (services == null) return const SizedBox.shrink();
            return Column(
              children: [
                if (widget.access == RecoveryAccess.evaluation)
                  SafeArea(
                    bottom: false,
                    child: Material(
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(RecoveryText.evaluation.inContext(context)),
                      ),
                    ),
                  ),
                Expanded(
                  child: ReminderLifecycle(
                    key: ObjectKey(services),
                    cubit: services<ReminderCubit>(),
                    child: RecoveryEntry(
                      open: _openRecovery,
                      child: MyApp(services: services, locale: widget.locale),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

/// Reads operation ownership synchronously even between the user's tap and the
/// next frame, when the visual back button and PopScope may still be enabled.
final class _RecoveryRoute extends MaterialPageRoute<void> {
  /// Binds pop admission to this installation-level [recovery] owner.
  _RecoveryRoute({required super.builder, required this.recovery});

  /// Null for an explanation-only route that has no operations to drain.
  final RecoveryCubit? recovery;

  /// Covers system back and the application back button at command admission.
  @override
  RoutePopDisposition get popDisposition =>
      recovery?.busy == true || recovery?.unresolved == true
      ? RoutePopDisposition.doNotPop
      : super.popDisposition;
}

/// Supported locale set shared by both navigation scopes.
const zamaanLocales = [Locale('en'), Locale('fa')];

/// Safe bilingual guidance for storage failure before any route is available.
final class _StorageUnavailable extends StatelessWidget {
  /// [retry] opens the exact same database without resetting or replacing it.
  const _StorageUnavailable({required this.access, required this.retry});

  /// Build gate explanation, even when there is no engine.
  final RecoveryAccess access;

  /// User-initiated retry action.
  final VoidCallback retry;

  /// Displays sanitized information and a single non-destructive action.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(RecoveryText.storageTitle.inContext(context))),
    body: RecoveryBody(
      child: EditorSection(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: ZamaanDesign.space,
          children: [
            Semantics(
              liveRegion: true,
              header: true,
              child: Text(
                RecoveryText.storageFailed.inContext(context),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Text(RecoveryText.storageKeep.inContext(context)),
            Text(RecoveryText.storageHelp.inContext(context)),
            if (access != RecoveryAccess.evaluation)
              Text(RecoveryText.forAccess(access).inContext(context)),
            FilledButton.icon(
              onPressed: retry,
              icon: const Icon(Icons.refresh),
              label: Text(RecoveryText.retry.inContext(context)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Exposes the profile presentation preference above all routed views. Theme
/// follows platform brightness independently of the selected display mode.
class MyApp extends StatelessWidget {
  /// Creates MyApp from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [services] binds all routed builders to one hydrated workspace.
  /// [locale] shares the startup shell's optional locale override.
  const MyApp({super.key, this.services, this.locale});

  /// Captured registry supplied by startup. Direct widget tests may omit it.
  final GetIt? services;

  /// Optional locale override for correlated startup and workspace rendering.
  final Locale? locale;

  /// Provides routed editors with localized Material controls, display mode and
  /// the shared reminder dependencies. Locale changes retain the same router
  /// and route-owned drafts; the explicit locale override is for render hosts.
  @override
  Widget build(BuildContext context) {
    final workspace = services ?? sl;
    final regional = workspace.isRegistered<RegionalPreferences>()
        ? workspace<RegionalPreferences>()
        : null;
    return RegionalLocaleBuilder(
      preferences: regional,
      overrideLocale: locale,
      builder: (context, effectiveLocale) =>
          _workspaceApp(workspace, regional, effectiveLocale),
    );
  }

  /// Builds the existing router with independent regional and density scopes.
  Widget _workspaceApp(
    GetIt workspace,
    RegionalPreferences? regional,
    Locale? effectiveLocale,
  ) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Zamaan',
      routerConfig: workspace<GoRouter>(),
      theme: ZamaanDesign.light,
      darkTheme: ZamaanDesign.dark,
      locale: effectiveLocale,
      supportedLocales: zamaanLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => ReminderScope(
        repository: workspace<ReminderManagement>(),
        worker: workspace<ReminderCubit>(),
        resolver: workspace<ScheduleTemporalResolver>(),
        identity: workspace<CurrentUserProvider>(),
        child: DisplayModeScope(
          preferences: workspace<DisplayPreferences>(),
          child: RegionalPreferenceScope(preferences: regional, child: child!),
        ),
      ),
    );
  }
}
