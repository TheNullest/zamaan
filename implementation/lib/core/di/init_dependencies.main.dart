part of 'init_dependencies.imports.dart';

final sl = GetIt.instance;
Future<void> init() async {
  // 0. Register secure storage + Hive encryption service, then initialise Hive
  //    (register adapters & open boxes) with an AES cipher so every box is
  //    encrypted at rest with a key held in the platform keystore.
  sl.registerLazySingleton<FlutterSecureStorageWrapper>(FlutterSecureStorageWrapperImpl.new);
  sl.registerLazySingleton<HiveEncryptionService>(
    () => HiveEncryptionServiceImpl(sl<FlutterSecureStorageWrapper>()),
  );

  final encryptionKey = await sl<HiveEncryptionService>().getEncryptionKey();
  await HiveInitializer.init(encryptionCipher: HiveAesCipher(encryptionKey));

  // 1. Register Hive boxes (must be after HiveInitializer.init())
  initHiveBoxes();

  // 2. Register hive data sources (depend on boxes)
  initHiveDataSources();

  // 3. Register mappers (pure Dart, no dependencies)
  initMappers();

  // 4. Register current user provider
  await initUserProvider();

  // 5. Register local-user use cases
  initUseCases();

  // 6. Register repositories (depend on data sources, mappers, current user)
  initRepositories();

  // 7. Register presentation layer (viewmodels/controllers)
  initPresentation();
}
