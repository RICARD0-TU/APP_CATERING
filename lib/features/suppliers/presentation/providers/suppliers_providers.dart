import 'package:catering_app/features/suppliers/data/models/supplier_model.dart';
import 'package:catering_app/features/suppliers/data/repositories/suppliers_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<SuppliersRepository> suppliersRepositoryProvider =
    Provider<SuppliersRepository>((Ref ref) {
      return SuppliersRepository();
    });

final suppliersStreamProvider = StreamProvider<List<SupplierModel>>((Ref ref) {
  final SuppliersRepository repository = ref.watch(suppliersRepositoryProvider);

  return repository.watchSuppliers();
});

final supplierByIdProvider = FutureProvider.family<SupplierModel?, String>((
  Ref ref,
  String supplierId,
) {
  final SuppliersRepository repository = ref.watch(suppliersRepositoryProvider);

  return repository.getSupplierById(supplierId);
});
