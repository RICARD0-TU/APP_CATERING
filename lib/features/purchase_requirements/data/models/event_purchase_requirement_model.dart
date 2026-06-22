import 'package:cloud_firestore/cloud_firestore.dart';

class EventPurchaseRequirementModel {
  const EventPurchaseRequirementModel({
    required this.id,
    required this.eventId,
    required this.menuId,
    required this.supplyId,
    required this.nombre,
    required this.tipoInsumo,
    required this.unidad,
    required this.cantidadPorPersona,
    required this.cantidadCalculada,
    required this.margenSeguridad,
    required this.cantidadConMargen,
    required this.cantidadAComprar,
    required this.costoUnitarioReferencial,
    required this.costoEstimado,
    required this.requiereFrio,
    required this.fechaSugeridaCompra,
    required this.estado,
    required this.observaciones,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String eventId;
  final String menuId;
  final String supplyId;
  final String nombre;
  final String tipoInsumo;
  final String unidad;
  final num cantidadPorPersona;
  final num cantidadCalculada;
  final num margenSeguridad;
  final num cantidadConMargen;
  final num cantidadAComprar;
  final num costoUnitarioReferencial;
  final num costoEstimado;
  final bool requiereFrio;
  final DateTime? fechaSugeridaCompra;
  final String estado;
  final String observaciones;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory EventPurchaseRequirementModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data() ?? <String, dynamic>{};

    return EventPurchaseRequirementModel(
      id: document.id,
      eventId: _readString(data, 'eventId'),
      menuId: _readString(data, 'menuId'),
      supplyId: _readString(data, 'supplyId'),
      nombre: _readString(data, 'nombre'),
      tipoInsumo: _readString(data, 'tipoInsumo'),
      unidad: _readString(data, 'unidad'),
      cantidadPorPersona: _readNum(data, 'cantidadPorPersona'),
      cantidadCalculada: _readNum(data, 'cantidadCalculada'),
      margenSeguridad: _readNum(data, 'margenSeguridad'),
      cantidadConMargen: _readNum(data, 'cantidadConMargen'),
      cantidadAComprar: _readNum(data, 'cantidadAComprar'),
      costoUnitarioReferencial: _readNum(data, 'costoUnitarioReferencial'),
      costoEstimado: _readNum(data, 'costoEstimado'),
      requiereFrio: _readBool(data, 'requiereFrio'),
      fechaSugeridaCompra: _readDateTime(data, 'fechaSugeridaCompra'),
      estado: _readString(data, 'estado'),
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
      'menuId': menuId,
      'supplyId': supplyId,
      'nombre': nombre,
      'tipoInsumo': tipoInsumo,
      'unidad': unidad,
      'cantidadPorPersona': cantidadPorPersona,
      'cantidadCalculada': cantidadCalculada,
      'margenSeguridad': margenSeguridad,
      'cantidadConMargen': cantidadConMargen,
      'cantidadAComprar': cantidadAComprar,
      'costoUnitarioReferencial': costoUnitarioReferencial,
      'costoEstimado': costoEstimado,
      'requiereFrio': requiereFrio,
      'fechaSugeridaCompra': fechaSugeridaCompra == null
          ? null
          : Timestamp.fromDate(fechaSugeridaCompra!),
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

  static String _readString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is String ? value : '';
  }

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is num ? value : 0;
  }

  static bool _readBool(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is bool ? value : false;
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
