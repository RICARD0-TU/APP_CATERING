import 'package:catering_app/core/constants/app_roles.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AppUserModel {
  const AppUserModel({
    required this.uid,
    required this.dni,
    required this.nombres,
    required this.apellidos,
    required this.email,
    required this.telefono,
    required this.roles,
    required this.rolPrincipal,
    required this.activo,
    required this.tarifaBase,
    required this.especialidad,
    required this.validadoPorApi,
    required this.fechaValidacion,
    required this.fechaCreacion,
    required this.fechaActualizacion,
    required this.creadoPor,
  });

  final String uid;
  final String dni;
  final String nombres;
  final String apellidos;
  final String email;
  final String telefono;
  final List<String> roles;
  final String rolPrincipal;
  final bool activo;
  final num tarifaBase;
  final String especialidad;
  final bool validadoPorApi;
  final DateTime? fechaValidacion;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;
  final String creadoPor;

  String get nombreCompleto {
    final String fullName = '$nombres $apellidos'.trim();
    return fullName.isEmpty ? email : fullName;
  }

  bool get tieneRolPmv {
    return AppRoles.isPmv1Role(rolPrincipal);
  }

  bool hasRole(String role) {
    return roles.contains(AppRoles.normalize(role));
  }

  factory AppUserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic>? data = document.data();

    if (data == null) {
      throw StateError('El documento de usuario no contiene datos.');
    }

    final String uid = _readString(
      data,
      'uid',
      fallback: _readString(data, 'id', fallback: document.id),
    );
    final String primaryRole = _readPrimaryRole(data);
    final List<String> roles = _readRoles(data, primaryRole);
    final String fullName = _readString(
      data,
      'nombreCompleto',
      fallback: _readString(data, 'nombre'),
    );

    return AppUserModel(
      uid: uid,
      dni: _readString(data, 'dni'),
      nombres: _readString(data, 'nombres', fallback: fullName),
      apellidos: _readString(data, 'apellidos'),
      email: _readString(data, 'email', fallback: _readString(data, 'correo')),
      telefono: _readString(data, 'telefono'),
      roles: roles,
      rolPrincipal: primaryRole,
      activo: _readActive(data),
      tarifaBase: _readNum(data, 'tarifaBase'),
      especialidad: _readString(data, 'especialidad'),
      validadoPorApi: _readBool(data, 'validadoPorApi'),
      fechaValidacion: _readDateTime(data, 'fechaValidacion'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
      creadoPor: _readString(data, 'creadoPor'),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'id': uid,
      'dni': dni,
      'nombres': nombres,
      'apellidos': apellidos,
      'nombreCompleto': nombreCompleto,
      'nombre': nombreCompleto,
      'email': email,
      'correo': email,
      'telefono': telefono,
      'roles': roles,
      'rolPrincipal': rolPrincipal,
      'rol': rolPrincipal,
      'role': rolPrincipal,
      'activo': activo,
      'active': activo,
      'estado': activo ? 'activo' : 'inactivo',
      'tarifaBase': tarifaBase,
      'especialidad': especialidad,
      'validadoPorApi': validadoPorApi,
      'fechaValidacion': fechaValidacion == null
          ? null
          : Timestamp.fromDate(fechaValidacion!),
      'fechaCreacion': fechaCreacion == null
          ? null
          : Timestamp.fromDate(fechaCreacion!),
      'fechaActualizacion': fechaActualizacion == null
          ? null
          : Timestamp.fromDate(fechaActualizacion!),
      'creadoPor': creadoPor,
    };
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

  static bool _readBool(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    if (value is bool) {
      return value;
    }
    return false;
  }

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    if (value is num) {
      return value;
    }
    return 0;
  }

  static List<String> _readStringList(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is List) {
      return value.whereType<String>().toList();
    }

    return <String>[];
  }

  static List<String> _readRoles(
    Map<String, dynamic> data,
    String primaryRole,
  ) {
    final Set<String> roles = <String>{};

    for (final String role in _readStringList(data, 'roles')) {
      final String normalizedRole = AppRoles.normalize(role);
      if (AppRoles.isPmv1Role(normalizedRole)) {
        roles.add(normalizedRole);
      }
    }

    for (final String key in <String>['rolPrincipal', 'rol', 'role']) {
      final String normalizedRole = AppRoles.normalize(_readString(data, key));
      if (AppRoles.isPmv1Role(normalizedRole)) {
        roles.add(normalizedRole);
      }
    }

    if (AppRoles.isPmv1Role(primaryRole)) {
      roles.add(primaryRole);
    }

    return roles.toList();
  }

  static String _readPrimaryRole(Map<String, dynamic> data) {
    for (final String key in <String>['rolPrincipal', 'rol', 'role']) {
      final String role = AppRoles.normalize(_readString(data, key));
      if (AppRoles.isPmv1Role(role)) {
        return role;
      }
    }

    for (final String role in _readStringList(data, 'roles')) {
      final String normalizedRole = AppRoles.normalize(role);
      if (AppRoles.isPmv1Role(normalizedRole)) {
        return normalizedRole;
      }
    }

    return '';
  }

  static bool _readActive(Map<String, dynamic> data) {
    final Object? activo = data['activo'];
    if (activo is bool) {
      return activo;
    }

    final Object? active = data['active'];
    if (active is bool) {
      return active;
    }

    final String estado = _readString(data, 'estado').trim().toLowerCase();
    return estado == 'activo';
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
