import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/logistics/data/models/event_logistics_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventLogisticsRepository {
  EventLogisticsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _eventLogisticsDocument(
    String eventId,
  ) {
    return _firestore
        .collection(AppCollections.eventos)
        .doc(eventId)
        .collection(AppCollections.logistica)
        .doc('principal');
  }

  Stream<EventLogisticsModel?> watchLogisticsByEvent(String eventId) {
    return _eventLogisticsDocument(eventId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> snapshot,
    ) {
      if (!snapshot.exists) {
        return null;
      }

      return EventLogisticsModel.fromFirestore(snapshot, eventId: eventId);
    });
  }

  Future<void> saveLogistics({
    required EventLogisticsModel logistics,
    required bool isNew,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> logisticsDocument =
        _eventLogisticsDocument(logistics.eventId);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(logistics.eventId);

    batch.set(
      logisticsDocument,
      logistics.toSaveMap(isNew: isNew),
      SetOptions(merge: true),
    );

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updateLogisticsStatus({
    required String eventId,
    required String status,
    required String updatedBy,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> logisticsDocument =
        _eventLogisticsDocument(eventId);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    batch.update(logisticsDocument, <String, dynamic>{
      'estado': status,
      'actualizadoPor': updatedBy,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    final Map<String, dynamic> eventUpdate = <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };

    if (status == AppLogisticsStatus.enRuta) {
      eventUpdate['estado'] = AppEventStatus.enRuta;
    }

    if (status == AppLogisticsStatus.entregado) {
      eventUpdate['estado'] = AppEventStatus.enEjecucion;
    }

    if (status == AppLogisticsStatus.finalizado) {
      eventUpdate['estado'] = AppEventStatus.finalizado;
    }

    batch.update(eventDocument, eventUpdate);

    await batch.commit();
  }

  Future<void> deleteLogistics({required String eventId}) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> logisticsDocument =
        _eventLogisticsDocument(eventId);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    batch.delete(logisticsDocument);

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
