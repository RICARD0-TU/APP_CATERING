import 'package:cloud_firestore/cloud_firestore.dart';

class EventProductionModel {
  const EventProductionModel({
    required this.eventId,
    required this.responsableId,
    required this.responsableNombre,
    required this.estado,
    required this.menu,
    required this.restricciones,
    required this.horaDespacho,
    required this.observaciones,
    required this.asignadoPor,
    required this.fechaAsignacion,
    required this.fechaActualizacion,
  });

  final String eventId;
  final String responsableId;
  final String responsableNombre;
  final String estado;
  final String menu;
  final List<String> restricciones;
  final String horaDespacho;
  final String observaciones;
  final String asignadoPor;
  final DateTime? fechaAsignacion;
  final DateTime? fechaActualizacion;

  factory EventProductionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document, {
    String? eventId,
  }) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de producción no contiene datos.');
    }

    return EventProductionModel(
      eventId: _readString(data, 'eventId', fallback: eventId ?? document.id),
      responsableId: _readString(data, 'responsableId'),
      responsableNombre: _readString(data, 'responsableNombre'),
      estado: _readString(data, 'estado'),
      menu: _readString(data, 'menu'),
      restricciones: _readStringList(data, 'restricciones'),
      horaDespacho: _readString(data, 'horaDespacho'),
      observaciones: _readString(data, 'observaciones'),
      asignadoPor: _readString(data, 'asignadoPor'),
      fechaAsignacion: _readDateTime(data, 'fechaAsignacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'eventId': eventId,
      'responsableId': responsableId,
      'responsableNombre': responsableNombre,
      'estado': estado,
      'menu': menu,
      'restricciones': restricciones,
      'horaDespacho': horaDespacho,
      'observaciones': observaciones,
      'asignadoPor': asignadoPor,
      'fechaAsignacion': fechaAsignacion == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(fechaAsignacion!),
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

  static List<String> _readStringList(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is List) {
      return value.whereType<String>().toList();
    }

    return <String>[];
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
