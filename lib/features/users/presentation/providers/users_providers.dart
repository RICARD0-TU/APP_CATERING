import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final StreamProvider<List<AppUserModel>> usersStreamProvider =
    StreamProvider<List<AppUserModel>>((Ref ref) {
      final repository = ref.watch(usersRepositoryProvider);
      return repository.watchUsers();
    });

final StreamProvider<List<AppUserModel>> staffUsersStreamProvider =
    StreamProvider<List<AppUserModel>>((Ref ref) {
      final repository = ref.watch(usersRepositoryProvider);
      return repository.watchUsersByRole(AppRoles.staff);
    });

final StreamProvider<List<AppUserModel>> kitchenUsersStreamProvider =
    StreamProvider<List<AppUserModel>>((Ref ref) {
      final repository = ref.watch(usersRepositoryProvider);
      return repository.watchUsersByRole(AppRoles.cocina);
    });
