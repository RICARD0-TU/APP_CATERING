import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/incidents/data/models/incident_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class IncidentsRepository {
  IncidentsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _incidentsCollection(
    String eventId,
  ) {
    return _firestore
        .collection(AppCollections.eventos)
        .doc(eventId)
        .collection(AppCollections.incidentes);
  }

  Stream<List<IncidentModel>> watchIncidentsByEvent(String eventId) {
    return _incidentsCollection(eventId).snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<IncidentModel> incidents = snapshot.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
        return IncidentModel.fromFirestore(document, eventId: eventId);
      }).toList();

      incidents.sort((IncidentModel first, IncidentModel second) {
        final DateTime firstDate =
            first.fechaReporte ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime secondDate =
            second.fechaReporte ?? DateTime.fromMillisecondsSinceEpoch(0);

        return secondDate.compareTo(firstDate);
      });

      return incidents;
    });
  }

  Future<void> createIncident(IncidentModel incident) async {
    await _incidentsCollection(incident.eventId).add(incident.toCreateMap());
  }

  Future<void> updateIncidentStatus({
    required String eventId,
    required String incidentId,
    required String status,
    required String updatedBy,
  }) async {
    final bool closesIncident =
        status == AppIncidentStatus.resuelto ||
        status == AppIncidentStatus.rechazado ||
        status == AppIncidentStatus.cargadoAlCosto;

    await _incidentsCollection(
      eventId,
    ).doc(incidentId).update(<String, dynamic>{
      'estado': status,
      'resueltoPorId': closesIncident ? updatedBy : '',
      'fechaResolucion': closesIncident ? FieldValue.serverTimestamp() : null,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteIncident({
    required String eventId,
    required String incidentId,
  }) async {
    await _incidentsCollection(eventId).doc(incidentId).delete();
  }
}
