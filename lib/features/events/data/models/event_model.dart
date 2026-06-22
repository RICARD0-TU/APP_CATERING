import 'package:cloud_firestore/cloud_firestore.dart';

class EventModel {
  const EventModel({
    required this.id,
    required this.clienteNombre,
    required this.clienteTelefono,
    required this.fechaEvento,
    required this.horaMontaje,
    required this.horaServicio,
    required this.horaDesmontaje,
    required this.direccion,
    required this.latitud,
    required this.longitud,
    required this.tipoEvento,
    required this.numeroInvitados,
    required this.menuGeneral,
    required this.restricciones,
    required this.observacionesInternas,
    required this.estado,
    required this.responsableCocinaId,
    required this.creadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String clienteNombre;
  final String clienteTelefono;
  final DateTime? fechaEvento;
  final String horaMontaje;
  final String horaServicio;
  final String horaDesmontaje;
  final String direccion;
  final double? latitud;
  final double? longitud;
  final String tipoEvento;
  final int numeroInvitados;
  final String menuGeneral;
  final List<String> restricciones;
  final String observacionesInternas;
  final String estado;
  final String responsableCocinaId;
  final String creadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory EventModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de evento no contiene datos.');
    }

    final Map<String, dynamic>? ubicacion =
        data['ubicacionGeo'] is Map<String, dynamic>
        ? data['ubicacionGeo'] as Map<String, dynamic>
        : null;

    return EventModel(
      id: document.id,
      clienteNombre: _readString(data, 'clienteNombre'),
      clienteTelefono: _readString(data, 'clienteTelefono'),
      fechaEvento: _readDateTime(data, 'fechaEvento'),
      horaMontaje: _readString(data, 'horaMontaje'),
      horaServicio: _readString(data, 'horaServicio'),
      horaDesmontaje: _readString(data, 'horaDesmontaje'),
      direccion: _readString(data, 'direccion'),
      latitud: _readDouble(ubicacion, 'lat'),
      longitud: _readDouble(ubicacion, 'lng'),
      tipoEvento: _readString(data, 'tipoEvento'),
      numeroInvitados: _readInt(data, 'numeroInvitados'),
      menuGeneral: _readString(data, 'menuGeneral'),
      restricciones: _readStringList(data, 'restricciones'),
      observacionesInternas: _readString(data, 'observacionesInternas'),
      estado: _readString(data, 'estado'),
      responsableCocinaId: _readString(data, 'responsableCocinaId'),
      creadoPor: _readString(data, 'creadoPor'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'clienteNombre': clienteNombre,
      'clienteTelefono': clienteTelefono,
      'fechaEvento': fechaEvento == null
          ? null
          : Timestamp.fromDate(fechaEvento!),
      'horaMontaje': horaMontaje,
      'horaServicio': horaServicio,
      'horaDesmontaje': horaDesmontaje,
      'direccion': direccion,
      'ubicacionGeo': <String, dynamic>{'lat': latitud, 'lng': longitud},
      'tipoEvento': tipoEvento,
      'numeroInvitados': numeroInvitados,
      'menuGeneral': menuGeneral,
      'restricciones': restricciones,
      'observacionesInternas': observacionesInternas,
      'estado': estado,
      'responsableCocinaId': responsableCocinaId,
      'creadoPor': creadoPor,
      'fechaCreacion': FieldValue.serverTimestamp(),
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return <String, dynamic>{
      'clienteNombre': clienteNombre,
      'clienteTelefono': clienteTelefono,
      'fechaEvento': fechaEvento == null
          ? null
          : Timestamp.fromDate(fechaEvento!),
      'horaMontaje': horaMontaje,
      'horaServicio': horaServicio,
      'horaDesmontaje': horaDesmontaje,
      'direccion': direccion,
      'ubicacionGeo': <String, dynamic>{'lat': latitud, 'lng': longitud},
      'tipoEvento': tipoEvento,
      'numeroInvitados': numeroInvitados,
      'menuGeneral': menuGeneral,
      'restricciones': restricciones,
      'observacionesInternas': observacionesInternas,
      'estado': estado,
      'responsableCocinaId': responsableCocinaId,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };
  }

  EventModel copyWith({
    String? id,
    String? clienteNombre,
    String? clienteTelefono,
    DateTime? fechaEvento,
    String? horaMontaje,
    String? horaServicio,
    String? horaDesmontaje,
    String? direccion,
    double? latitud,
    double? longitud,
    String? tipoEvento,
    int? numeroInvitados,
    String? menuGeneral,
    List<String>? restricciones,
    String? observacionesInternas,
    String? estado,
    String? responsableCocinaId,
    String? creadoPor,
    DateTime? fechaCreacion,
    DateTime? fechaActualizacion,
  }) {
    return EventModel(
      id: id ?? this.id,
      clienteNombre: clienteNombre ?? this.clienteNombre,
      clienteTelefono: clienteTelefono ?? this.clienteTelefono,
      fechaEvento: fechaEvento ?? this.fechaEvento,
      horaMontaje: horaMontaje ?? this.horaMontaje,
      horaServicio: horaServicio ?? this.horaServicio,
      horaDesmontaje: horaDesmontaje ?? this.horaDesmontaje,
      direccion: direccion ?? this.direccion,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      tipoEvento: tipoEvento ?? this.tipoEvento,
      numeroInvitados: numeroInvitados ?? this.numeroInvitados,
      menuGeneral: menuGeneral ?? this.menuGeneral,
      restricciones: restricciones ?? this.restricciones,
      observacionesInternas:
          observacionesInternas ?? this.observacionesInternas,
      estado: estado ?? this.estado,
      responsableCocinaId: responsableCocinaId ?? this.responsableCocinaId,
      creadoPor: creadoPor ?? this.creadoPor,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
    );
  }

  static EventModel empty({required String creadoPor}) {
    return EventModel(
      id: '',
      clienteNombre: '',
      clienteTelefono: '',
      fechaEvento: null,
      horaMontaje: '',
      horaServicio: '',
      horaDesmontaje: '',
      direccion: '',
      latitud: null,
      longitud: null,
      tipoEvento: '',
      numeroInvitados: 0,
      menuGeneral: '',
      restricciones: <String>[],
      observacionesInternas: '',
      estado: 'confirmado',
      responsableCocinaId: '',
      creadoPor: creadoPor,
      fechaCreacion: null,
      fechaActualizacion: null,
    );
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

  static int _readInt(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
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
