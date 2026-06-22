import 'package:cloud_firestore/cloud_firestore.dart';

class IncidentModel {
  const IncidentModel({
    required this.id,
    required this.eventId,
    required this.tipo,
    required this.descripcion,
    required this.prioridad,
    required this.estado,
    required this.rolReporta,
    required this.reportadoPorId,
    required this.reportadoPorNombre,
    required this.latitud,
    required this.longitud,
    required this.fotoLocalPath,
    required this.fotoUrl,
    required this.pendienteSubida,
    required this.resueltoPorId,
    required this.fechaReporte,
    required this.fechaActualizacion,
    required this.fechaResolucion,
  });

  final String id;
  final String eventId;
  final String tipo;
  final String descripcion;
  final String prioridad;
  final String estado;
  final String rolReporta;
  final String reportadoPorId;
  final String reportadoPorNombre;
  final double? latitud;
  final double? longitud;
  final String? fotoLocalPath;
  final String? fotoUrl;
  final bool pendienteSubida;
  final String resueltoPorId;
  final DateTime? fechaReporte;
  final DateTime? fechaActualizacion;
  final DateTime? fechaResolucion;

  factory IncidentModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document, {
    required String eventId,
  }) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de incidencia no contiene datos.');
    }

    final Map<String, dynamic>? ubicacion =
        data['ubicacionGeo'] is Map<String, dynamic>
        ? data['ubicacionGeo'] as Map<String, dynamic>
        : null;

    return IncidentModel(
      id: document.id,
      eventId: _readString(data, 'eventId', fallback: eventId),
      tipo: _readString(data, 'tipo'),
      descripcion: _readString(data, 'descripcion'),
      prioridad: _readString(data, 'prioridad'),
      estado: _readString(data, 'estado'),
      rolReporta: _readString(data, 'rolReporta'),
      reportadoPorId: _readString(data, 'reportadoPorId'),
      reportadoPorNombre: _readString(data, 'reportadoPorNombre'),
      latitud: _readDouble(ubicacion, 'lat'),
      longitud: _readDouble(ubicacion, 'lng'),
      fotoLocalPath: _readNullableString(data, 'fotoLocalPath'),
      fotoUrl: _readNullableString(data, 'fotoUrl'),
      pendienteSubida: _readBool(data, 'pendienteSubida'),
      resueltoPorId: _readString(data, 'resueltoPorId'),
      fechaReporte: _readDateTime(data, 'fechaReporte'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
      fechaResolucion: _readDateTime(data, 'fechaResolucion'),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'eventId': eventId,
      'tipo': tipo,
      'descripcion': descripcion,
      'prioridad': prioridad,
      'estado': estado,
      'rolReporta': rolReporta,
      'reportadoPorId': reportadoPorId,
      'reportadoPorNombre': reportadoPorNombre,
      'ubicacionGeo': <String, dynamic>{'lat': latitud, 'lng': longitud},
      'fotoLocalPath': fotoLocalPath,
      'fotoUrl': fotoUrl,
      'pendienteSubida': pendienteSubida,
      'resueltoPorId': resueltoPorId,
      'fechaReporte': FieldValue.serverTimestamp(),
      'fechaActualizacion': FieldValue.serverTimestamp(),
      'fechaResolucion': fechaResolucion == null
          ? null
          : Timestamp.fromDate(fechaResolucion!),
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

  static String? _readNullableString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is String && value.trim().isNotEmpty) {
      return value;
    }

    return null;
  }

  static bool _readBool(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is bool) {
      return value;
    }

    return false;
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
