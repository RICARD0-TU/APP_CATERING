import 'package:cloud_firestore/cloud_firestore.dart';

class EventPaymentModel {
  const EventPaymentModel({
    required this.id,
    required this.eventId,
    required this.tipo,
    required this.concepto,
    required this.metodoPago,
    required this.monto,
    required this.estado,
    required this.observaciones,
    required this.registradoPor,
    required this.fechaPago,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String eventId;
  final String tipo;
  final String concepto;
  final String metodoPago;
  final num monto;
  final String estado;
  final String observaciones;
  final String registradoPor;
  final DateTime? fechaPago;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory EventPaymentModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document, {
    required String eventId,
  }) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de pago no contiene datos.');
    }

    return EventPaymentModel(
      id: document.id,
      eventId: _readString(data, 'eventId', fallback: eventId),
      tipo: _readString(data, 'tipo'),
      concepto: _readString(data, 'concepto'),
      metodoPago: _readString(data, 'metodoPago'),
      monto: _readNum(data, 'monto'),
      estado: _readString(data, 'estado'),
      observaciones: _readString(data, 'observaciones'),
      registradoPor: _readString(data, 'registradoPor'),
      fechaPago: _readDateTime(data, 'fechaPago'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'eventId': eventId,
      'tipo': tipo,
      'concepto': concepto,
      'metodoPago': metodoPago,
      'monto': monto,
      'estado': estado,
      'observaciones': observaciones,
      'registradoPor': registradoPor,
      'fechaPago': fechaPago == null ? null : Timestamp.fromDate(fechaPago!),
      'fechaCreacion': FieldValue.serverTimestamp(),
      'fechaActualizacion': FieldValue.serverTimestamp(),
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
