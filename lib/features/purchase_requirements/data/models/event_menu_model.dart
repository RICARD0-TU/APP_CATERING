import 'package:cloud_firestore/cloud_firestore.dart';

class EventMenuModel {
  const EventMenuModel({
    required this.id,
    required this.eventId,
    required this.menuId,
    required this.menuNombreSnapshot,
    required this.tipoServicioSnapshot,
    required this.precioPorPersona,
    required this.invitados,
    required this.margenSeguridad,
    required this.ventaEstimada,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String eventId;
  final String menuId;
  final String menuNombreSnapshot;
  final String tipoServicioSnapshot;
  final num precioPorPersona;
  final int invitados;
  final num margenSeguridad;
  final num ventaEstimada;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory EventMenuModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data() ?? <String, dynamic>{};

    return EventMenuModel(
      id: document.id,
      eventId: _readString(data, 'eventId'),
      menuId: _readString(data, 'menuId'),
      menuNombreSnapshot: _readString(data, 'menuNombreSnapshot'),
      tipoServicioSnapshot: _readString(data, 'tipoServicioSnapshot'),
      precioPorPersona: _readNum(data, 'precioPorPersona'),
      invitados: _readInt(data, 'invitados'),
      margenSeguridad: _readNum(data, 'margenSeguridad'),
      ventaEstimada: _readNum(data, 'ventaEstimada'),
      creadoPor: _readString(data, 'creadoPor'),
      actualizadoPor: _readString(data, 'actualizadoPor'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toMap({required bool isNew}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'eventId': eventId,
      'menuId': menuId,
      'menuNombreSnapshot': menuNombreSnapshot,
      'tipoServicioSnapshot': tipoServicioSnapshot,
      'precioPorPersona': precioPorPersona,
      'invitados': invitados,
      'margenSeguridad': margenSeguridad,
      'ventaEstimada': ventaEstimada,
      'creadoPor': creadoPor,
      'actualizadoPor': actualizadoPor,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };

    if (isNew) {
      data['fechaCreacion'] = FieldValue.serverTimestamp();
    }

    return data;
  }

  static String _readString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is String ? value : '';
  }

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is num ? value : 0;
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
