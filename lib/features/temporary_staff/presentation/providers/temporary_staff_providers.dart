import 'package:catering_app/features/temporary_staff/data/models/temporary_staff_model.dart';
import 'package:catering_app/features/temporary_staff/data/repositories/temporary_staff_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<TemporaryStaffRepository> temporaryStaffRepositoryProvider =
    Provider<TemporaryStaffRepository>((Ref ref) {
      return TemporaryStaffRepository();
    });

final temporaryStaffStreamProvider = StreamProvider<List<TemporaryStaffModel>>((
  Ref ref,
) {
  final TemporaryStaffRepository repository = ref.watch(
    temporaryStaffRepositoryProvider,
  );

  return repository.watchTemporaryStaff();
});

final temporaryStaffByIdProvider =
    FutureProvider.family<TemporaryStaffModel?, String>((
      Ref ref,
      String staffId,
    ) {
      final TemporaryStaffRepository repository = ref.watch(
        temporaryStaffRepositoryProvider,
      );

      return repository.getTemporaryStaffById(staffId);
    });
