import 'package:cloud_firestore/cloud_firestore.dart';

class EventLogisticsModel {
  const EventLogisticsModel({
    required this.eventId,
    required this.vehiculo,
    required this.placa,
    required this.conductorNombre,
    required this.conductorTelefono,
    required this.horaSalida,
    required this.horaEstimadaLlegada,
    required this.estado,
    required this.observaciones,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String eventId;
  final String vehiculo;
  final String placa;
  final String conductorNombre;
  final String conductorTelefono;
  final String horaSalida;
  final String horaEstimadaLlegada;
  final String estado;
  final String observaciones;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory EventLogisticsModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document, {
    required String eventId,
  }) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de logística no contiene datos.');
    }

    return EventLogisticsModel(
      eventId: _readString(data, 'eventId', fallback: eventId),
      vehiculo: _readString(data, 'vehiculo'),
      placa: _readString(data, 'placa'),
      conductorNombre: _readString(data, 'conductorNombre'),
      conductorTelefono: _readString(data, 'conductorTelefono'),
      horaSalida: _readString(data, 'horaSalida'),
      horaEstimadaLlegada: _readString(data, 'horaEstimadaLlegada'),
      estado: _readString(data, 'estado'),
      observaciones: _readString(data, 'observaciones'),
      creadoPor: _readString(data, 'creadoPor'),
      actualizadoPor: _readString(data, 'actualizadoPor'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toSaveMap({required bool isNew}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'eventId': eventId,
      'vehiculo': vehiculo,
      'placa': placa,
      'conductorNombre': conductorNombre,
      'conductorTelefono': conductorTelefono,
      'horaSalida': horaSalida,
      'horaEstimadaLlegada': horaEstimadaLlegada,
      'estado': estado,
      'observaciones': observaciones,
      'creadoPor': creadoPor,
      'actualizadoPor': actualizadoPor,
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
