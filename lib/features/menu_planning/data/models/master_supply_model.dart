import 'package:cloud_firestore/cloud_firestore.dart';

class MasterSupplyModel {
  const MasterSupplyModel({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.tipoInsumo,
    this.imagenUrl = '',
    required this.unidadCompra,
    required this.costoReferencial,
    required this.requiereFrio,
    required this.diasCompraAntesEvento,
    required this.proveedorSugeridoId,
    required this.proveedorNombreSnapshot,
    required this.activo,
    required this.observaciones,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String codigo;
  final String nombre;
  final String categoria;
  final String tipoInsumo;
  final String imagenUrl;
  final String unidadCompra;
  final num costoReferencial;
  final bool requiereFrio;
  final int diasCompraAntesEvento;
  final String proveedorSugeridoId;
  final String proveedorNombreSnapshot;
  final bool activo;
  final String observaciones;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory MasterSupplyModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data() ?? <String, dynamic>{};

    return MasterSupplyModel(
      id: document.id,
      codigo: _readString(data, 'codigo'),
      nombre: _readString(data, 'nombre'),
      categoria: _readString(data, 'categoria'),
      tipoInsumo: _readString(data, 'tipoInsumo'),
      imagenUrl: _readString(
        data,
        'imagenUrl',
        fallback: _readString(data, 'fotoUrl'),
      ),
      unidadCompra: _readString(data, 'unidadCompra'),
      costoReferencial: _readNum(data, 'costoReferencial'),
      requiereFrio: _readBool(data, 'requiereFrio'),
      diasCompraAntesEvento: _readInt(data, 'diasCompraAntesEvento'),
      proveedorSugeridoId: _readString(data, 'proveedorSugeridoId'),
      proveedorNombreSnapshot: _readString(data, 'proveedorNombreSnapshot'),
      activo: _readBool(data, 'activo', fallback: true),
      observaciones: _readString(data, 'observaciones'),
      creadoPor: _readString(data, 'creadoPor'),
      actualizadoPor: _readString(data, 'actualizadoPor'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toSaveMap({required bool isNew}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'codigo': codigo,
      'nombre': nombre,
      'categoria': categoria,
      'tipoInsumo': tipoInsumo,
      'imagenUrl': imagenUrl,
      'unidadCompra': unidadCompra,
      'costoReferencial': costoReferencial,
      'requiereFrio': requiereFrio,
      'diasCompraAntesEvento': diasCompraAntesEvento,
      'proveedorSugeridoId': proveedorSugeridoId,
      'proveedorNombreSnapshot': proveedorNombreSnapshot,
      'activo': activo,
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
    return value is String ? value : fallback;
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

  static bool _readBool(
    Map<String, dynamic> data,
    String key, {
    bool fallback = false,
  }) {
    final Object? value = data[key];
    return value is bool ? value : fallback;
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
