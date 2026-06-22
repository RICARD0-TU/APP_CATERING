import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/costs/data/models/event_cost_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventCostsRepository {
  EventCostsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _costsCollection(String eventId) {
    return _firestore
        .collection(AppCollections.eventos)
        .doc(eventId)
        .collection(AppCollections.costos);
  }

  Stream<List<EventCostModel>> watchCostsByEvent(String eventId) {
    return _costsCollection(eventId).snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<EventCostModel> costs = snapshot.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
        return EventCostModel.fromFirestore(document, eventId: eventId);
      }).toList();

      costs.sort((EventCostModel first, EventCostModel second) {
        final DateTime firstDate =
            first.fechaCosto ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime secondDate =
            second.fechaCosto ?? DateTime.fromMillisecondsSinceEpoch(0);

        return secondDate.compareTo(firstDate);
      });

      return costs;
    });
  }

  Future<EventCostModel?> getCostById({
    required String eventId,
    required String costId,
  }) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _costsCollection(eventId).doc(costId).get();

    if (!snapshot.exists) {
      return null;
    }

    return EventCostModel.fromFirestore(snapshot, eventId: eventId);
  }

  Future<void> createCost(EventCostModel cost) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> costDocument =
        _costsCollection(cost.eventId).doc();

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(cost.eventId);

    batch.set(costDocument, cost.toSaveMap(isNew: true));

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updateCost(EventCostModel cost) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> costDocument =
        _costsCollection(cost.eventId).doc(cost.id);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(cost.eventId);

    batch.set(
      costDocument,
      cost.toSaveMap(isNew: false),
      SetOptions(merge: true),
    );

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updateCostStatus({
    required String eventId,
    required String costId,
    required String status,
    required String updatedBy,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> costDocument =
        _costsCollection(eventId).doc(costId);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    batch.update(costDocument, <String, dynamic>{
      'estado': status,
      'actualizadoPor': updatedBy,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> deleteCost({
    required String eventId,
    required String costId,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> costDocument =
        _costsCollection(eventId).doc(costId);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    batch.delete(costDocument);

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
