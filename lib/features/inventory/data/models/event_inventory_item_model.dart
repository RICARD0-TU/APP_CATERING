import 'package:cloud_firestore/cloud_firestore.dart';

class EventInventoryItemModel {
  const EventInventoryItemModel({
    required this.id,
    required this.eventId,
    required this.categoria,
    required this.nombre,
    required this.unidad,
    required this.cantidadPlanificada,
    required this.cantidadCargada,
    required this.cantidadRetornada,
    required this.estado,
    required this.observaciones,
    required this.costoUnitario,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String eventId;
  final String categoria;
  final String nombre;
  final String unidad;
  final num cantidadPlanificada;
  final num cantidadCargada;
  final num cantidadRetornada;
  final String estado;
  final String observaciones;
  final num costoUnitario;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory EventInventoryItemModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document, {
    required String eventId,
  }) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de inventario no contiene datos.');
    }

    return EventInventoryItemModel(
      id: document.id,
      eventId: _readString(data, 'eventId', fallback: eventId),
      categoria: _readString(data, 'categoria'),
      nombre: _readString(data, 'nombre'),
      unidad: _readString(data, 'unidad'),
      cantidadPlanificada: _readNum(data, 'cantidadPlanificada'),
      cantidadCargada: _readNum(data, 'cantidadCargada'),
      cantidadRetornada: _readNum(data, 'cantidadRetornada'),
      estado: _readString(data, 'estado'),
      observaciones: _readString(data, 'observaciones'),
      costoUnitario: _readNum(data, 'costoUnitario'),
      creadoPor: _readString(data, 'creadoPor'),
      actualizadoPor: _readString(data, 'actualizadoPor'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toSaveMap({required bool isNew}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'eventId': eventId,
      'categoria': categoria,
      'nombre': nombre,
      'unidad': unidad,
      'cantidadPlanificada': cantidadPlanificada,
      'cantidadCargada': cantidadCargada,
      'cantidadRetornada': cantidadRetornada,
      'estado': estado,
      'observaciones': observaciones,
      'costoUnitario': costoUnitario,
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
