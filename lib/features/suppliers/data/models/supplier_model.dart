import 'package:cloud_firestore/cloud_firestore.dart';

class SupplierModel {
  const SupplierModel({
    required this.id,
    required this.ruc,
    required this.razonSocial,
    required this.rubro,
    required this.contactoNombre,
    required this.contactoTelefono,
    required this.email,
    required this.direccionFiscal,
    required this.estadoSunat,
    required this.condicionSunat,
    required this.validadoPorApi,
    required this.fuenteValidacion,
    required this.estadoHomologacion,
    required this.activo,
    required this.observaciones,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaValidacion,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String ruc;
  final String razonSocial;
  final String rubro;
  final String contactoNombre;
  final String contactoTelefono;
  final String email;
  final String direccionFiscal;
  final String estadoSunat;
  final String condicionSunat;
  final bool validadoPorApi;
  final String fuenteValidacion;
  final String estadoHomologacion;
  final bool activo;
  final String observaciones;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaValidacion;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  factory SupplierModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento del proveedor no contiene datos.');
    }

    return SupplierModel(
      id: document.id,
      ruc: _readString(data, 'ruc'),
      razonSocial: _readString(data, 'razonSocial'),
      rubro: _readString(data, 'rubro'),
      contactoNombre: _readString(data, 'contactoNombre'),
      contactoTelefono: _readString(data, 'contactoTelefono'),
      email: _readString(data, 'email'),
      direccionFiscal: _readString(data, 'direccionFiscal'),
      estadoSunat: _readString(data, 'estadoSunat'),
      condicionSunat: _readString(data, 'condicionSunat'),
      validadoPorApi: _readBool(data, 'validadoPorApi'),
      fuenteValidacion: _readString(data, 'fuenteValidacion'),
      estadoHomologacion: _readString(data, 'estadoHomologacion'),
      activo: _readBool(data, 'activo', fallback: true),
      observaciones: _readString(data, 'observaciones'),
      creadoPor: _readString(data, 'creadoPor'),
      actualizadoPor: _readString(data, 'actualizadoPor'),
      fechaValidacion: _readDateTime(data, 'fechaValidacion'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toSaveMap({required bool isNew}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'ruc': ruc,
      'razonSocial': razonSocial,
      'rubro': rubro,
      'contactoNombre': contactoNombre,
      'contactoTelefono': contactoTelefono,
      'email': email,
      'direccionFiscal': direccionFiscal,
      'estadoSunat': estadoSunat,
      'condicionSunat': condicionSunat,
      'validadoPorApi': validadoPorApi,
      'fuenteValidacion': fuenteValidacion,
      'estadoHomologacion': estadoHomologacion,
      'activo': activo,
      'observaciones': observaciones,
      'creadoPor': creadoPor,
      'actualizadoPor': actualizadoPor,
      'fechaValidacion': fechaValidacion == null
          ? null
          : Timestamp.fromDate(fechaValidacion!),
      'fechaActualizacion': FieldValue.serverTimestamp(),
    };

    if (isNew) {
      data['fechaCreacion'] = FieldValue.serverTimestamp();
    }

    return data;
  }

  static String _readString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is String) {
      return value;
    }

    return '';
  }

  static bool _readBool(
    Map<String, dynamic> data,
    String key, {
    bool fallback = false,
  }) {
    final Object? value = data[key];

    if (value is bool) {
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
