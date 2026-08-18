part of 'init_dependencies.imports.dart';

Future<void> initUserProvider() async {
  // Provide your concrete implementation of CurrentUserProvider
  final userProvider = CurrentUserProviderImpl(
    dataSource: sl<UserLocalDataSource>(),
    mapper: sl<UserMapper>(),
  );

  // Load the current user from storage. A read failure must not be mistaken
  // for "no user yet", which would let bootstrap create a duplicate user on
  // top of unreadable data, so it aborts initialisation instead.
  final loadResult = await userProvider.load();
  loadResult.fold((failure) => throw failure, (_) {});

  sl.registerLazySingleton<CurrentUserProvider>(() => userProvider);
}
