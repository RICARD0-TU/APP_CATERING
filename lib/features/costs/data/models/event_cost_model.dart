import 'package:cloud_firestore/cloud_firestore.dart';

class EventCostModel {
  const EventCostModel({
    required this.id,
    required this.eventId,
    required this.tipo,
    required this.proveedorId,
    required this.proveedorNombreSnapshot,
    required this.descripcion,
    required this.monto,
    required this.estado,
    required this.observaciones,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaCosto,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String eventId;
  final String tipo;
  final String proveedorId;
  final String proveedorNombreSnapshot;
  final String descripcion;
  final num monto;
  final String estado;
  final String observaciones;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaCosto;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory EventCostModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document, {
    required String eventId,
  }) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de costo no contiene datos.');
    }

    return EventCostModel(
      id: document.id,
      eventId: _readString(data, 'eventId', fallback: eventId),
      tipo: _readString(data, 'tipo'),
      proveedorId: _readString(data, 'proveedorId'),
      proveedorNombreSnapshot: _readString(data, 'proveedorNombreSnapshot'),
      descripcion: _readString(data, 'descripcion'),
      monto: _readNum(data, 'monto'),
      estado: _readString(data, 'estado'),
      observaciones: _readString(data, 'observaciones'),
      creadoPor: _readString(data, 'creadoPor'),
      actualizadoPor: _readString(data, 'actualizadoPor'),
      fechaCosto: _readDateTime(data, 'fechaCosto'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toSaveMap({required bool isNew}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'eventId': eventId,
      'tipo': tipo,
      'proveedorId': proveedorId,
      'proveedorNombreSnapshot': proveedorNombreSnapshot,
      'descripcion': descripcion,
      'monto': monto,
      'estado': estado,
      'observaciones': observaciones,
      'creadoPor': creadoPor,
      'actualizadoPor': actualizadoPor,
      'fechaCosto': fechaCosto == null ? null : Timestamp.fromDate(fechaCosto!),
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };

    if (isNew) {
      data['fechaCreacion'] = FieldValue.serverTimestamp();
    }

    return data;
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

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is num) {
      return value;
    }

    return 0;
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
