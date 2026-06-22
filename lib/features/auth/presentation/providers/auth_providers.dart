import 'package:catering_app/features/auth/data/repositories/auth_repository.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:catering_app/features/users/data/repositories/users_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((Ref ref) {
      return AuthRepository();
    });

final Provider<UsersRepository> usersRepositoryProvider =
    Provider<UsersRepository>((Ref ref) {
      return UsersRepository();
    });

final StreamProvider<User?> authStateProvider = StreamProvider<User?>((
  Ref ref,
) {
  final AuthRepository repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges();
});

final StreamProvider<AppUserModel?> currentAppUserProvider =
    StreamProvider<AppUserModel?>((Ref ref) {
      final AsyncValue<User?> authState = ref.watch(authStateProvider);

      return authState.when(
        data: (User? user) {
          if (user == null) {
            return Stream<AppUserModel?>.value(null);
          }

          final UsersRepository usersRepository = ref.watch(
            usersRepositoryProvider,
          );
          return usersRepository.watchUserByUid(user.uid);
        },
        loading: () => Stream<AppUserModel?>.value(null),
        error: (Object error, StackTrace stackTrace) =>
            Stream<AppUserModel?>.value(null),
      );
    });
