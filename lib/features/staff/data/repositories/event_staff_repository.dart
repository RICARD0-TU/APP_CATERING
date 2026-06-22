import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/staff/data/models/event_staff_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventStaffRepository {
  EventStaffRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _eventStaffCollection(
    String eventId,
  ) {
    return _firestore
        .collection(AppCollections.eventos)
        .doc(eventId)
        .collection(AppCollections.staff);
  }

  CollectionReference<Map<String, dynamic>> _userAssignmentsCollection(
    String userId,
  ) {
    return _firestore
        .collection(AppCollections.usuarios)
        .doc(userId)
        .collection(AppCollections.asignacionesStaff);
  }

  Stream<List<EventStaffModel>> watchStaffByEvent(String eventId) {
    return _eventStaffCollection(eventId).snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<EventStaffModel> staff = snapshot.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
        return EventStaffModel.fromFirestore(document, eventId: eventId);
      }).toList();

      staff.sort((EventStaffModel first, EventStaffModel second) {
        return first.nombreSnapshot.compareTo(second.nombreSnapshot);
      });

      return staff;
    });
  }

  Stream<List<EventStaffModel>> watchAssignmentsByUser(String userId) {
    return _userAssignmentsCollection(userId).snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<EventStaffModel> assignments = snapshot.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
        return EventStaffModel.fromFirestore(document, eventId: document.id);
      }).toList();

      assignments.sort((EventStaffModel first, EventStaffModel second) {
        return first.eventId.compareTo(second.eventId);
      });

      return assignments;
    });
  }

  Future<void> assignStaffToEvent({
    required String eventId,
    required EventStaffModel assignment,
  }) async {
    final Map<String, dynamic> data = assignment.toMap();

    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> eventStaffDocument =
        _eventStaffCollection(eventId).doc(assignment.usuarioId);

    final DocumentReference<Map<String, dynamic>> userAssignmentDocument =
        _userAssignmentsCollection(assignment.usuarioId).doc(eventId);

    batch.set(eventStaffDocument, data, SetOptions(merge: true));

    batch.set(userAssignmentDocument, data, SetOptions(merge: true));

    await batch.commit();
  }

  Future<void> registerCheckIn({
    required String eventId,
    required String usuarioId,
    required double latitud,
    required double longitud,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> eventStaffDocument =
        _eventStaffCollection(eventId).doc(usuarioId);

    final DocumentReference<Map<String, dynamic>> userAssignmentDocument =
        _userAssignmentsCollection(usuarioId).doc(eventId);

    final Map<String, dynamic> data = <String, dynamic>{
      'checkIn': <String, dynamic>{
        'realizado': true,
        'horaServidor': FieldValue.serverTimestamp(),
        'ubicacionGeo': <String, dynamic>{'lat': latitud, 'lng': longitud},
      },
      'estado': AppStaffEventStatus.checkInRealizado,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };

    batch.update(eventStaffDocument, data);
    batch.update(userAssignmentDocument, data);

    await batch.commit();
  }

  Future<void> registerCheckOut({
    required String eventId,
    required String usuarioId,
    required double latitud,
    required double longitud,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> eventStaffDocument =
        _eventStaffCollection(eventId).doc(usuarioId);

    final DocumentReference<Map<String, dynamic>> userAssignmentDocument =
        _userAssignmentsCollection(usuarioId).doc(eventId);

    final Map<String, dynamic> data = <String, dynamic>{
      'checkOut': <String, dynamic>{
        'realizado': true,
        'horaServidor': FieldValue.serverTimestamp(),
        'ubicacionGeo': <String, dynamic>{'lat': latitud, 'lng': longitud},
      },
      'estado': AppStaffEventStatus.checkOutRealizado,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };

    batch.update(eventStaffDocument, data);
    batch.update(userAssignmentDocument, data);

    await batch.commit();
  }

  Future<void> removeStaffFromEvent({
    required String eventId,
    required String usuarioId,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> eventStaffDocument =
        _eventStaffCollection(eventId).doc(usuarioId);

    final DocumentReference<Map<String, dynamic>> userAssignmentDocument =
        _userAssignmentsCollection(usuarioId).doc(eventId);

    batch.delete(eventStaffDocument);
    batch.delete(userAssignmentDocument);

    await batch.commit();
  }
}
