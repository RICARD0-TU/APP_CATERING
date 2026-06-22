import 'package:cloud_firestore/cloud_firestore.dart';

class ChecklistItemModel {
  const ChecklistItemModel({
    required this.id,
    required this.eventId,
    required this.titulo,
    required this.descripcion,
    required this.rolAsignado,
    required this.usuarioAsignadoId,
    required this.etapa,
    required this.prioridad,
    required this.estado,
    required this.obligatoria,
    required this.creadoPor,
    required this.completadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
    required this.fechaCompletado,
  });

  final String id;
  final String eventId;
  final String titulo;
  final String descripcion;
  final String rolAsignado;
  final String usuarioAsignadoId;
  final String etapa;
  final String prioridad;
  final String estado;
  final bool obligatoria;
  final String creadoPor;
  final String completadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;
  final DateTime? fechaCompletado;

  factory ChecklistItemModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document, {
    required String eventId,
  }) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de checklist no contiene datos.');
    }

    return ChecklistItemModel(
      id: document.id,
      eventId: _readString(data, 'eventId', fallback: eventId),
      titulo: _readString(data, 'titulo'),
      descripcion: _readString(data, 'descripcion'),
      rolAsignado: _readString(data, 'rolAsignado'),
      usuarioAsignadoId: _readString(data, 'usuarioAsignadoId'),
      etapa: _readString(data, 'etapa'),
      prioridad: _readString(data, 'prioridad'),
      estado: _readString(data, 'estado'),
      obligatoria: _readBool(data, 'obligatoria'),
      creadoPor: _readString(data, 'creadoPor'),
      completadoPor: _readString(data, 'completadoPor'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
      fechaCompletado: _readDateTime(data, 'fechaCompletado'),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'eventId': eventId,
      'titulo': titulo,
      'descripcion': descripcion,
      'rolAsignado': rolAsignado,
      'usuarioAsignadoId': usuarioAsignadoId,
      'etapa': etapa,
      'prioridad': prioridad,
      'estado': estado,
      'obligatoria': obligatoria,
      'creadoPor': creadoPor,
      'completadoPor': completadoPor,
      'fechaCreacion': FieldValue.serverTimestamp(),
      'fechaActualizacion': FieldValue.serverTimestamp(),
      'fechaCompletado': fechaCompletado == null
          ? null
          : Timestamp.fromDate(fechaCompletado!),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return <String, dynamic>{
      'eventId': eventId,
      'titulo': titulo,
      'descripcion': descripcion,
      'rolAsignado': rolAsignado,
      'usuarioAsignadoId': usuarioAsignadoId,
      'etapa': etapa,
      'prioridad': prioridad,
      'estado': estado,
      'obligatoria': obligatoria,
      'creadoPor': creadoPor,
      'completadoPor': completadoPor,
      'fechaActualizacion': FieldValue.serverTimestamp(),
      'fechaCompletado': fechaCompletado == null
          ? null
          : Timestamp.fromDate(fechaCompletado!),
    };
  }

  static String _readString(
    Map<String, dynamic> data,
    String key, {
    String fallback = '',
  }) {
    final Object? value = data[key];

    if (value is String) {
      return value;
    }

    return fallback;
  }

  static bool _readBool(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is bool) {
      return value;
    }

    return false;
  }

  static DateTime? _readDateTime(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }
}
