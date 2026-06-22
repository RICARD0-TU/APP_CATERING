import 'package:cloud_firestore/cloud_firestore.dart';

class EventPurchaseItemModel {
  const EventPurchaseItemModel({
    required this.requirementId,
    required this.supplyId,
    required this.nombre,
    required this.tipoInsumo,
    required this.unidad,
    required this.cantidadRequerida,
    required this.cantidadComprada,
    required this.costoUnitarioReal,
    required this.subtotalReal,
    required this.estadoRecepcion,
    required this.observaciones,
  });

  final String requirementId;
  final String supplyId;
  final String nombre;
  final String tipoInsumo;
  final String unidad;
  final num cantidadRequerida;
  final num cantidadComprada;
  final num costoUnitarioReal;
  final num subtotalReal;
  final String estadoRecepcion;
  final String observaciones;

  factory EventPurchaseItemModel.fromMap(Map<String, dynamic> data) {
    return EventPurchaseItemModel(
      requirementId: _readString(data, 'requirementId'),
      supplyId: _readString(data, 'supplyId'),
      nombre: _readString(data, 'nombre'),
      tipoInsumo: _readString(data, 'tipoInsumo'),
      unidad: _readString(data, 'unidad'),
      cantidadRequerida: _readNum(data, 'cantidadRequerida'),
      cantidadComprada: _readNum(data, 'cantidadComprada'),
      costoUnitarioReal: _readNum(data, 'costoUnitarioReal'),
      subtotalReal: _readNum(data, 'subtotalReal'),
      estadoRecepcion: _readString(data, 'estadoRecepcion'),
      observaciones: _readString(data, 'observaciones'),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'requirementId': requirementId,
      'supplyId': supplyId,
      'nombre': nombre,
      'tipoInsumo': tipoInsumo,
      'unidad': unidad,
      'cantidadRequerida': cantidadRequerida,
      'cantidadComprada': cantidadComprada,
      'costoUnitarioReal': costoUnitarioReal,
      'subtotalReal': subtotalReal,
      'estadoRecepcion': estadoRecepcion,
      'observaciones': observaciones,
    };
  }

  static String _readString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is String ? value : '';
  }

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is num ? value : 0;
  }
}

class EventPurchaseModel {
  const EventPurchaseModel({
    required this.id,
    required this.eventId,
    required this.proveedorNombre,
    required this.fechaCompra,
    required this.estado,
    required this.totalEstimado,
    required this.totalReal,
    required this.items,
    required this.observaciones,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String eventId;
  final String proveedorNombre;
  final DateTime? fechaCompra;
  final String estado;
  final num totalEstimado;
  final num totalReal;
  final List<EventPurchaseItemModel> items;
  final String observaciones;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory EventPurchaseModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data() ?? <String, dynamic>{};
    final Object? rawItems = data['items'];

    final List<EventPurchaseItemModel> parsedItems = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (Map item) => EventPurchaseItemModel.fromMap(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : <EventPurchaseItemModel>[];

    return EventPurchaseModel(
      id: document.id,
      eventId: _readString(data, 'eventId'),
      proveedorNombre: _readString(data, 'proveedorNombre'),
      fechaCompra: _readDateTime(data, 'fechaCompra'),
      estado: _readString(data, 'estado'),
      totalEstimado: _readNum(data, 'totalEstimado'),
      totalReal: _readNum(data, 'totalReal'),
      items: parsedItems,
      observaciones: _readString(data, 'observaciones'),
      creadoPor: _readString(data, 'creadoPor'),
      actualizadoPor: _readString(data, 'actualizadoPor'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toMap({required bool isNew}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'eventId': eventId,
      'proveedorNombre': proveedorNombre,
      'fechaCompra': fechaCompra == null
          ? null
          : Timestamp.fromDate(fechaCompra!),
      'estado': estado,
      'totalEstimado': totalEstimado,
      'totalReal': totalReal,
      'items': items
          .map((EventPurchaseItemModel item) => item.toMap())
          .toList(),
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

  static String _readString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is String ? value : '';
  }

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is num ? value : 0;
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
