import 'package:cloud_firestore/cloud_firestore.dart';

class MenuModel {
  const MenuModel({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.tipoServicio,
    required this.descripcion,
    this.imagenUrl = '',
    required this.precioPorPersona,
    required this.margenSugerido,
    required this.activo,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String codigo;
  final String nombre;
  final String tipoServicio;
  final String descripcion;
  final String imagenUrl;
  final num precioPorPersona;
  final num margenSugerido;
  final bool activo;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory MenuModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data() ?? <String, dynamic>{};

    return MenuModel(
      id: document.id,
      codigo: _readString(data, 'codigo'),
      nombre: _readString(data, 'nombre'),
      tipoServicio: _readString(data, 'tipoServicio'),
      descripcion: _readString(data, 'descripcion'),
      imagenUrl: _readString(
        data,
        'imagenUrl',
        fallback: _readString(data, 'fotoUrl'),
      ),
      precioPorPersona: _readNum(data, 'precioPorPersona'),
      margenSugerido: _readNum(data, 'margenSugerido'),
      activo: _readBool(data, 'activo', fallback: true),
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
      'tipoServicio': tipoServicio,
      'descripcion': descripcion,
      'imagenUrl': imagenUrl,
      'precioPorPersona': precioPorPersona,
      'margenSugerido': margenSugerido,
      'activo': activo,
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
