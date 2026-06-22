import 'package:cloud_firestore/cloud_firestore.dart';

class DocumentLookupResultModel {
  const DocumentLookupResultModel({
    required this.id,
    required this.tipoDocumento,
    required this.numeroDocumento,
    required this.nombreORazonSocial,
    required this.direccion,
    required this.estado,
    required this.condicion,
    required this.validado,
    required this.fuente,
    required this.mensaje,
    required this.consultadoPor,
    required this.fechaConsulta,
  });

  final String id;
  final String tipoDocumento;
  final String numeroDocumento;
  final String nombreORazonSocial;
  final String direccion;
  final String estado;
  final String condicion;
  final bool validado;
  final String fuente;
  final String mensaje;
  final String consultadoPor;
  final DateTime? fechaConsulta;

  factory DocumentLookupResultModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de validación no contiene datos.');
    }

    return DocumentLookupResultModel(
      id: document.id,
      tipoDocumento: _readString(data, 'tipoDocumento'),
      numeroDocumento: _readString(data, 'numeroDocumento'),
      nombreORazonSocial: _readString(data, 'nombreORazonSocial'),
      direccion: _readString(data, 'direccion'),
      estado: _readString(data, 'estado'),
      condicion: _readString(data, 'condicion'),
      validado: _readBool(data, 'validado'),
      fuente: _readString(data, 'fuente'),
      mensaje: _readString(data, 'mensaje'),
      consultadoPor: _readString(data, 'consultadoPor'),
      fechaConsulta: _readDateTime(data, 'fechaConsulta'),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'tipoDocumento': tipoDocumento,
      'numeroDocumento': numeroDocumento,
      'nombreORazonSocial': nombreORazonSocial,
      'direccion': direccion,
      'estado': estado,
      'condicion': condicion,
      'validado': validado,
      'fuente': fuente,
      'mensaje': mensaje,
      'consultadoPor': consultadoPor,
      'fechaConsulta': FieldValue.serverTimestamp(),
    };
  }

  static String _readString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is String) {
      return value;
    }

    return '';
  }

  static bool _readBool(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is bool) {
      return value;
    }

    return false;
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
