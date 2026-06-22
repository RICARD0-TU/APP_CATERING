import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/suppliers/data/models/supplier_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SuppliersRepository {
  SuppliersRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _suppliersCollection {
    return _firestore.collection(AppCollections.proveedores);
  }

  Stream<List<SupplierModel>> watchSuppliers() {
    return _suppliersCollection.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<SupplierModel> suppliers = snapshot.docs
          .map(SupplierModel.fromFirestore)
          .toList();

      suppliers.sort((SupplierModel first, SupplierModel second) {
        return first.razonSocial.compareTo(second.razonSocial);
      });

      return suppliers;
    });
  }

  Future<SupplierModel?> getSupplierById(String supplierId) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _suppliersCollection.doc(supplierId).get();

    if (!snapshot.exists) {
      return null;
    }

    return SupplierModel.fromFirestore(snapshot);
  }

  Future<void> createSupplier(SupplierModel supplier) async {
    await _suppliersCollection.add(supplier.toSaveMap(isNew: true));
  }

  Future<void> updateSupplier(SupplierModel supplier) async {
    await _suppliersCollection
        .doc(supplier.id)
        .set(supplier.toSaveMap(isNew: false), SetOptions(merge: true));
  }

  Future<void> deleteSupplier(String supplierId) async {
    await _suppliersCollection.doc(supplierId).delete();
  }
}
