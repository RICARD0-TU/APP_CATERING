import 'package:cloud_firestore/cloud_firestore.dart';

class EventStaffModel {
  const EventStaffModel({
    required this.eventId,
    required this.usuarioId,
    required this.nombreSnapshot,
    required this.funcion,
    required this.horaIngreso,
    required this.horaSalidaEstimada,
    required this.pagoAcordado,
    required this.vestimenta,
    required this.observaciones,
    required this.checkInRealizado,
    required this.checkInHoraServidor,
    required this.checkInLatitud,
    required this.checkInLongitud,
    required this.checkOutRealizado,
    required this.checkOutHoraServidor,
    required this.checkOutLatitud,
    required this.checkOutLongitud,
    required this.estado,
    required this.asignadoPor,
    required this.fechaAsignacion,
    required this.fechaActualizacion,
  });

  final String eventId;
  final String usuarioId;
  final String nombreSnapshot;
  final String funcion;
  final String horaIngreso;
  final String horaSalidaEstimada;
  final num pagoAcordado;
  final String vestimenta;
  final String observaciones;

  final bool checkInRealizado;
  final DateTime? checkInHoraServidor;
  final double? checkInLatitud;
  final double? checkInLongitud;

  final bool checkOutRealizado;
  final DateTime? checkOutHoraServidor;
  final double? checkOutLatitud;
  final double? checkOutLongitud;

  final String estado;
  final String asignadoPor;
  final DateTime? fechaAsignacion;
  final DateTime? fechaActualizacion;

  factory EventStaffModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document, {
    String? eventId,
  }) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de staff no contiene datos.');
    }

    final Map<String, dynamic>? checkIn = _readMap(data, 'checkIn');
    final Map<String, dynamic>? checkOut = _readMap(data, 'checkOut');

    final Map<String, dynamic>? checkInLocation = _readMap(
      checkIn,
      'ubicacionGeo',
    );
    final Map<String, dynamic>? checkOutLocation = _readMap(
      checkOut,
      'ubicacionGeo',
    );

    return EventStaffModel(
      eventId: _readString(data, 'eventId', fallback: eventId ?? ''),
      usuarioId: _readString(data, 'usuarioId', fallback: document.id),
      nombreSnapshot: _readString(data, 'nombreSnapshot'),
      funcion: _readString(data, 'funcion'),
      horaIngreso: _readString(data, 'horaIngreso'),
      horaSalidaEstimada: _readString(data, 'horaSalidaEstimada'),
      pagoAcordado: _readNum(data, 'pagoAcordado'),
      vestimenta: _readString(data, 'vestimenta'),
      observaciones: _readString(data, 'observaciones'),
      checkInRealizado: _readBool(checkIn, 'realizado'),
      checkInHoraServidor: _readDateTime(checkIn, 'horaServidor'),
      checkInLatitud: _readDouble(checkInLocation, 'lat'),
      checkInLongitud: _readDouble(checkInLocation, 'lng'),
      checkOutRealizado: _readBool(checkOut, 'realizado'),
      checkOutHoraServidor: _readDateTime(checkOut, 'horaServidor'),
      checkOutLatitud: _readDouble(checkOutLocation, 'lat'),
      checkOutLongitud: _readDouble(checkOutLocation, 'lng'),
      estado: _readString(data, 'estado'),
      asignadoPor: _readString(data, 'asignadoPor'),
      fechaAsignacion: _readDateTime(data, 'fechaAsignacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'eventId': eventId,
      'usuarioId': usuarioId,
      'nombreSnapshot': nombreSnapshot,
      'funcion': funcion,
      'horaIngreso': horaIngreso,
      'horaSalidaEstimada': horaSalidaEstimada,
      'pagoAcordado': pagoAcordado,
      'vestimenta': vestimenta,
      'observaciones': observaciones,
      'checkIn': <String, dynamic>{
        'realizado': checkInRealizado,
        'horaServidor': checkInHoraServidor == null
            ? null
            : Timestamp.fromDate(checkInHoraServidor!),
        'ubicacionGeo': <String, dynamic>{
          'lat': checkInLatitud,
          'lng': checkInLongitud,
        },
      },
      'checkOut': <String, dynamic>{
        'realizado': checkOutRealizado,
        'horaServidor': checkOutHoraServidor == null
            ? null
            : Timestamp.fromDate(checkOutHoraServidor!),
        'ubicacionGeo': <String, dynamic>{
          'lat': checkOutLatitud,
          'lng': checkOutLongitud,
        },
      },
      'estado': estado,
      'asignadoPor': asignadoPor,
      'fechaAsignacion': fechaAsignacion == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(fechaAsignacion!),
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };
  }

  static Map<String, dynamic>? _readMap(
    Map<String, dynamic>? data,
    String key,
  ) {
    if (data == null) {
      return null;
    }

    final Object? value = data[key];

    if (value is Map<String, dynamic>) {
      return value;
    }

    return null;
  }

  static String _readString(
    Map<String, dynamic>? data,
    String key, {
    String fallback = '',
  }) {
    if (data == null) {
      return fallback;
    }

    final Object? value = data[key];

    if (value is String) {
      return value;
    }

    return fallback;
  }

  static bool _readBool(Map<String, dynamic>? data, String key) {
    if (data == null) {
      return false;
    }

    final Object? value = data[key];

    if (value is bool) {
      return value;
    }

    return false;
  }

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is num) {
      return value;
    }

    return 0;
  }

  static double? _readDouble(Map<String, dynamic>? data, String key) {
    if (data == null) {
      return null;
    }

    final Object? value = data[key];

    if (value is double) {
      return value;
    }

    if (value is int) {
      return value.toDouble();
    }

    if (value is num) {
      return value.toDouble();
    }

    return null;
  }

  static DateTime? _readDateTime(Map<String, dynamic>? data, String key) {
    if (data == null) {
      return null;
    }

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
