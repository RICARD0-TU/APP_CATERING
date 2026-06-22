import 'package:cloud_firestore/cloud_firestore.dart';

class AuditLogModel {
  const AuditLogModel({
    required this.id,
    required this.eventId,
    required this.modulo,
    required this.accion,
    required this.descripcion,
    required this.usuarioId,
    required this.metadata,
    required this.fecha,
  });

  final String id;
  final String eventId;
  final String modulo;
  final String accion;
  final String descripcion;
  final String usuarioId;
  final Map<String, dynamic> metadata;
  final DateTime? fecha;

  factory AuditLogModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de auditoría no contiene datos.');
    }

    return AuditLogModel(
      id: document.id,
      eventId: _readString(data, 'eventId'),
      modulo: _readString(data, 'modulo'),
      accion: _readString(data, 'accion'),
      descripcion: _readString(data, 'descripcion'),
      usuarioId: _readString(data, 'usuarioId'),
      metadata: _readMap(data, 'metadata'),
      fecha: _readDateTime(data, 'fecha'),
    );
  }

  static String _readString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is String) {
      return value;
    }

    return '';
  }

  static Map<String, dynamic> _readMap(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is Map<String, dynamic>) {
      return value;
    }

    return <String, dynamic>{};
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
