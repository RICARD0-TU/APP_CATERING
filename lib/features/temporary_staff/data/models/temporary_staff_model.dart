import 'package:cloud_firestore/cloud_firestore.dart';

class TemporaryStaffModel {
  const TemporaryStaffModel({
    required this.id,
    required this.dni,
    required this.nombres,
    required this.apellidos,
    required this.telefono,
    required this.email,
    required this.funcion,
    required this.tarifaBase,
    required this.validadoPorApi,
    required this.fuenteValidacion,
    required this.estadoRegistro,
    required this.consentimientoTratamientoDatos,
    required this.activo,
    required this.observaciones,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaValidacion,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String dni;
  final String nombres;
  final String apellidos;
  final String telefono;
  final String email;
  final String funcion;
  final num tarifaBase;
  final bool validadoPorApi;
  final String fuenteValidacion;
  final String estadoRegistro;
  final bool consentimientoTratamientoDatos;
  final bool activo;
  final String observaciones;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaValidacion;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  String get nombreCompleto {
    return '$nombres $apellidos'.trim();
  }

  factory TemporaryStaffModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de personal temporal no contiene datos.');
    }

    return TemporaryStaffModel(
      id: document.id,
      dni: _readString(data, 'dni'),
      nombres: _readString(data, 'nombres'),
      apellidos: _readString(data, 'apellidos'),
      telefono: _readString(data, 'telefono'),
      email: _readString(data, 'email'),
      funcion: _readString(data, 'funcion'),
      tarifaBase: _readNum(data, 'tarifaBase'),
      validadoPorApi: _readBool(data, 'validadoPorApi'),
      fuenteValidacion: _readString(data, 'fuenteValidacion'),
      estadoRegistro: _readString(data, 'estadoRegistro'),
      consentimientoTratamientoDatos: _readBool(
        data,
        'consentimientoTratamientoDatos',
      ),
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
      'dni': dni,
      'nombres': nombres,
      'apellidos': apellidos,
      'telefono': telefono,
      'email': email,
      'funcion': funcion,
      'tarifaBase': tarifaBase,
      'validadoPorApi': validadoPorApi,
      'fuenteValidacion': fuenteValidacion,
      'estadoRegistro': estadoRegistro,
      'consentimientoTratamientoDatos': consentimientoTratamientoDatos,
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
