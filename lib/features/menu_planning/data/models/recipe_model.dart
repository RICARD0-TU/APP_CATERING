import 'package:cloud_firestore/cloud_firestore.dart';

class RecipeIngredientModel {
  const RecipeIngredientModel({
    required this.supplyId,
    required this.nombre,
    required this.tipoInsumo,
    required this.cantidadPorPorcion,
    required this.unidad,
    required this.costoReferencial,
  });

  final String supplyId;
  final String nombre;
  final String tipoInsumo;
  final num cantidadPorPorcion;
  final String unidad;
  final num costoReferencial;

  num get costoPorPorcion {
    return cantidadPorPorcion * costoReferencial;
  }

  factory RecipeIngredientModel.fromMap(Map<String, dynamic> data) {
    return RecipeIngredientModel(
      supplyId: _readString(data, 'supplyId'),
      nombre: _readString(data, 'nombre'),
      tipoInsumo: _readString(data, 'tipoInsumo'),
      cantidadPorPorcion: _readNum(data, 'cantidadPorPorcion'),
      unidad: _readString(data, 'unidad'),
      costoReferencial: _readNum(data, 'costoReferencial'),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'supplyId': supplyId,
      'nombre': nombre,
      'tipoInsumo': tipoInsumo,
      'cantidadPorPorcion': cantidadPorPorcion,
      'unidad': unidad,
      'costoReferencial': costoReferencial,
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

class RecipeModel {
  const RecipeModel({
    required this.id,
    required this.menuId,
    required this.nombre,
    this.imagenUrl = '',
    required this.porcionesBase,
    required this.ingredientes,
    required this.activo,
    required this.creadoPor,
    required this.actualizadoPor,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final String menuId;
  final String nombre;
  final String imagenUrl;
  final num porcionesBase;
  final List<RecipeIngredientModel> ingredientes;
  final bool activo;
  final String creadoPor;
  final String actualizadoPor;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  num get costoPorPorcion {
    return ingredientes.fold<num>(0, (
      num total,
      RecipeIngredientModel ingredient,
    ) {
      return total + ingredient.costoPorPorcion;
    });
  }

  factory RecipeModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data() ?? <String, dynamic>{};
    final Object? rawIngredients = data['ingredientes'];

    final List<RecipeIngredientModel> ingredients = rawIngredients is List
        ? rawIngredients
              .whereType<Map>()
              .map(
                (Map item) => RecipeIngredientModel.fromMap(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : <RecipeIngredientModel>[];

    return RecipeModel(
      id: document.id,
      menuId: _readString(data, 'menuId'),
      nombre: _readString(data, 'nombre'),
      imagenUrl: _readString(
        data,
        'imagenUrl',
        fallback: _readString(data, 'fotoUrl'),
      ),
      porcionesBase: _readNum(data, 'porcionesBase'),
      ingredientes: ingredients,
      activo: _readBool(data, 'activo', fallback: true),
      creadoPor: _readString(data, 'creadoPor'),
      actualizadoPor: _readString(data, 'actualizadoPor'),
      fechaCreacion: _readDateTime(data, 'fechaCreacion'),
      fechaActualizacion: _readDateTime(data, 'fechaActualizacion'),
    );
  }

  Map<String, dynamic> toSaveMap({required bool isNew}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'menuId': menuId,
      'nombre': nombre,
      'imagenUrl': imagenUrl,
      'porcionesBase': porcionesBase,
      'ingredientes': ingredientes
          .map((RecipeIngredientModel ingredient) => ingredient.toMap())
          .toList(),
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
