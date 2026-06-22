import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/temporary_staff/data/models/temporary_staff_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TemporaryStaffRepository {
  TemporaryStaffRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _temporaryStaffCollection {
    return _firestore.collection(AppCollections.personalTemporal);
  }

  Stream<List<TemporaryStaffModel>> watchTemporaryStaff() {
    return _temporaryStaffCollection.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<TemporaryStaffModel> staff = snapshot.docs
          .map(TemporaryStaffModel.fromFirestore)
          .toList();

      staff.sort((TemporaryStaffModel first, TemporaryStaffModel second) {
        return first.nombreCompleto.compareTo(second.nombreCompleto);
      });

      return staff;
    });
  }

  Future<TemporaryStaffModel?> getTemporaryStaffById(String staffId) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _temporaryStaffCollection.doc(staffId).get();

    if (!snapshot.exists) {
      return null;
    }

    return TemporaryStaffModel.fromFirestore(snapshot);
  }

  Future<void> createTemporaryStaff(TemporaryStaffModel staff) async {
    await _temporaryStaffCollection.add(staff.toSaveMap(isNew: true));
  }

  Future<void> updateTemporaryStaff(TemporaryStaffModel staff) async {
    await _temporaryStaffCollection
        .doc(staff.id)
        .set(staff.toSaveMap(isNew: false), SetOptions(merge: true));
  }

  Future<void> deleteTemporaryStaff(String staffId) async {
    await _temporaryStaffCollection.doc(staffId).delete();
  }
}
