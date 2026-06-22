import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/kitchen/data/models/event_production_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventProductionRepository {
  EventProductionRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _eventProductionDocument(
    String eventId,
  ) {
    return _firestore
        .collection(AppCollections.eventos)
        .doc(eventId)
        .collection(AppCollections.produccion)
        .doc('principal');
  }

  DocumentReference<Map<String, dynamic>> _userKitchenAssignmentDocument({
    required String userId,
    required String eventId,
  }) {
    return _firestore
        .collection(AppCollections.usuarios)
        .doc(userId)
        .collection(AppCollections.asignacionesCocina)
        .doc(eventId);
  }

  Stream<EventProductionModel?> watchProductionByEvent(String eventId) {
    return _eventProductionDocument(eventId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> snapshot,
    ) {
      if (!snapshot.exists) {
        return null;
      }

      return EventProductionModel.fromFirestore(snapshot, eventId: eventId);
    });
  }

  Stream<List<EventProductionModel>> watchAssignmentsByKitchenUser(
    String userId,
  ) {
    return _firestore
        .collection(AppCollections.usuarios)
        .doc(userId)
        .collection(AppCollections.asignacionesCocina)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          final List<EventProductionModel> assignments = snapshot.docs.map((
            QueryDocumentSnapshot<Map<String, dynamic>> document,
          ) {
            return EventProductionModel.fromFirestore(
              document,
              eventId: document.id,
            );
          }).toList();

          assignments.sort((
            EventProductionModel first,
            EventProductionModel second,
          ) {
            return first.eventId.compareTo(second.eventId);
          });

          return assignments;
        });
  }

  Future<void> assignKitchenToEvent({
    required String previousResponsableId,
    required EventProductionModel production,
  }) async {
    final Map<String, dynamic> data = production.toMap();

    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> eventProductionDocument =
        _eventProductionDocument(production.eventId);

    final DocumentReference<Map<String, dynamic>> newUserAssignmentDocument =
        _userKitchenAssignmentDocument(
          userId: production.responsableId,
          eventId: production.eventId,
        );

    batch.set(eventProductionDocument, data, SetOptions(merge: true));

    batch.set(newUserAssignmentDocument, data, SetOptions(merge: true));

    if (previousResponsableId.isNotEmpty &&
        previousResponsableId != production.responsableId) {
      final DocumentReference<Map<String, dynamic>>
      previousUserAssignmentDocument = _userKitchenAssignmentDocument(
        userId: previousResponsableId,
        eventId: production.eventId,
      );

      batch.delete(previousUserAssignmentDocument);
    }

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(production.eventId);

    batch.update(eventDocument, <String, dynamic>{
      'responsableCocinaId': production.responsableId,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updateProductionStatus({
    required String eventId,
    required String responsableId,
    required String status,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> eventProductionDocument =
        _eventProductionDocument(eventId);

    final DocumentReference<Map<String, dynamic>> userAssignmentDocument =
        _userKitchenAssignmentDocument(userId: responsableId, eventId: eventId);

    final Map<String, dynamic> data = <String, dynamic>{
      'estado': status,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };

    batch.update(eventProductionDocument, data);
    batch.update(userAssignmentDocument, data);

    await batch.commit();
  }

  Future<void> removeKitchenFromEvent({
    required String eventId,
    required String responsableId,
  }) async {
    final WriteBatch batch = _firestore.batch();

    batch.delete(_eventProductionDocument(eventId));

    if (responsableId.isNotEmpty) {
      batch.delete(
        _userKitchenAssignmentDocument(userId: responsableId, eventId: eventId),
      );
    }

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    batch.update(eventDocument, <String, dynamic>{
      'responsableCocinaId': '',
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
