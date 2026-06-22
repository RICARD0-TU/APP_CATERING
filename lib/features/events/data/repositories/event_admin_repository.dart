import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/audit/data/repositories/audit_repository.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventAdminRepository {
  EventAdminRepository({
    required AuditRepository auditRepository,
    FirebaseFirestore? firestore,
  }) : _auditRepository = auditRepository,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  final AuditRepository _auditRepository;

  Future<void> updateEventDetails({
    required EventModel currentEvent,
    required String clienteNombre,
    required String clienteTelefono,
    required String tipoEvento,
    required int numeroInvitados,
    required DateTime? fechaEvento,
    required String horaMontaje,
    required String horaServicio,
    required String horaDesmontaje,
    required String direccion,
    required double? latitud,
    required double? longitud,
    required String menuGeneral,
    required List<String> restricciones,
    required String observacionesInternas,
    required String estado,
    required String updatedBy,
  }) async {
    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(currentEvent.id);

    final Map<String, dynamic> newData = <String, dynamic>{
      'clienteNombre': clienteNombre,
      'clienteTelefono': clienteTelefono,
      'tipoEvento': tipoEvento,
      'numeroInvitados': numeroInvitados,
      'fechaEvento': fechaEvento == null
          ? null
          : Timestamp.fromDate(fechaEvento),
      'horaMontaje': horaMontaje,
      'horaServicio': horaServicio,
      'horaDesmontaje': horaDesmontaje,
      'direccion': direccion,
      'ubicacionGeo': <String, dynamic>{'lat': latitud, 'lng': longitud},
      'menuGeneral': menuGeneral,
      'restricciones': restricciones,
      'observacionesInternas': observacionesInternas,
      'estado': estado,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };

    await eventDocument.update(newData);

    await _auditRepository.registerEventAudit(
      eventId: currentEvent.id,
      modulo: 'eventos',
      accion: 'edicion_evento',
      descripcion: 'Se editaron los datos principales del evento.',
      usuarioId: updatedBy,
      metadata: <String, dynamic>{
        'clienteNombreAnterior': currentEvent.clienteNombre,
        'clienteNombreNuevo': clienteNombre,
        'estadoAnterior': currentEvent.estado,
        'estadoNuevo': estado,
        'numeroInvitadosAnterior': currentEvent.numeroInvitados,
        'numeroInvitadosNuevo': numeroInvitados,
      },
    );
  }

  Future<void> registerManualAudit({
    required String eventId,
    required String modulo,
    required String accion,
    required String descripcion,
    required String usuarioId,
  }) async {
    await _auditRepository.registerEventAudit(
      eventId: eventId,
      modulo: modulo,
      accion: accion,
      descripcion: descripcion,
      usuarioId: usuarioId,
    );
  }
}
