import 'dart:math' as math;

import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/menu_planning/data/models/master_supply_model.dart';
import 'package:catering_app/features/menu_planning/data/models/menu_model.dart';
import 'package:catering_app/features/menu_planning/data/models/recipe_model.dart';
import 'package:catering_app/features/purchase_requirements/data/models/event_menu_model.dart';
import 'package:catering_app/features/purchase_requirements/data/models/event_purchase_requirement_model.dart';
import 'package:catering_app/features/purchase_requirements/data/models/purchase_event_info_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventPurchaseRequirementsRepository {
  EventPurchaseRequirementsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _eventReference(String eventId) {
    return _firestore.collection(AppCollections.eventos).doc(eventId);
  }

  CollectionReference<Map<String, dynamic>> _requirements(String eventId) {
    return _eventReference(
      eventId,
    ).collection(AppCollections.requerimientosCompra);
  }

  DocumentReference<Map<String, dynamic>> _eventMenu(String eventId) {
    return _eventReference(
      eventId,
    ).collection(AppCollections.menusEvento).doc('principal');
  }

  DocumentReference<Map<String, dynamic>> _estimatedMenuCost(String eventId) {
    return _eventReference(
      eventId,
    ).collection(AppCollections.costos).doc('compras_menu_estimadas');
  }

  Stream<PurchaseEventInfoModel?> watchEventInfo(String eventId) {
    return _eventReference(eventId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> snapshot,
    ) {
      if (!snapshot.exists) {
        return null;
      }

      return PurchaseEventInfoModel.fromFirestore(snapshot);
    });
  }

  Stream<EventMenuModel?> watchEventMenu(String eventId) {
    return _eventMenu(eventId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> snapshot,
    ) {
      if (!snapshot.exists) {
        return null;
      }

      return EventMenuModel.fromFirestore(snapshot);
    });
  }

  Stream<List<EventPurchaseRequirementModel>> watchRequirements(
    String eventId,
  ) {
    return _requirements(eventId).orderBy('nombre').snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      return snapshot.docs
          .map(EventPurchaseRequirementModel.fromFirestore)
          .toList();
    });
  }

  Future<void> generateRequirements({
    required String eventId,
    required MenuModel menu,
    required List<RecipeModel> recipes,
    required List<MasterSupplyModel> supplies,
    required int invitados,
    required num margenSeguridad,
    required DateTime fechaEvento,
    required String userId,
  }) async {
    if (!menu.activo) {
      throw Exception('El menú seleccionado está inactivo.');
    }

    if (invitados <= 0) {
      throw Exception('La cantidad de invitados debe ser mayor a cero.');
    }

    if (margenSeguridad < 0 || margenSeguridad > 50) {
      throw Exception('El margen de seguridad debe estar entre 0% y 50%.');
    }

    final List<RecipeModel> selectedRecipes = recipes.where((
      RecipeModel recipe,
    ) {
      return recipe.menuId == menu.id && recipe.activo;
    }).toList();

    if (selectedRecipes.isEmpty) {
      throw Exception('El menú seleccionado no tiene recetas activas.');
    }

    for (final RecipeModel recipe in selectedRecipes) {
      if (recipe.ingredientes.isEmpty) {
        throw Exception('La receta ${recipe.nombre} no tiene ingredientes.');
      }
    }

    final Map<String, MasterSupplyModel> activeSupplyById =
        <String, MasterSupplyModel>{};

    for (final MasterSupplyModel supply in supplies) {
      if (supply.activo) {
        activeSupplyById[supply.id] = supply;
      }
    }

    final Map<String, _RequirementAccumulator> grouped =
        <String, _RequirementAccumulator>{};

    final List<String> inactiveOrMissingSupplies = <String>[];

    for (final RecipeModel recipe in selectedRecipes) {
      for (final RecipeIngredientModel ingredient in recipe.ingredientes) {
        final MasterSupplyModel? supply = activeSupplyById[ingredient.supplyId];

        if (supply == null) {
          inactiveOrMissingSupplies.add(ingredient.nombre);
          continue;
        }

        final String key = supply.id;

        final _RequirementAccumulator current =
            grouped[key] ??
            _RequirementAccumulator(
              supplyId: supply.id,
              nombre: supply.nombre,
              tipoInsumo: supply.tipoInsumo,
              unidad: supply.unidadCompra,
              costoUnitarioReferencial: supply.costoReferencial,
              requiereFrio: supply.requiereFrio,
              diasCompraAntesEvento: supply.diasCompraAntesEvento,
            );

        current.cantidadPorPersona += ingredient.cantidadPorPorcion;
        grouped[key] = current;
      }
    }

    if (inactiveOrMissingSupplies.isNotEmpty) {
      throw Exception(
        'Hay insumos inactivos o no encontrados: '
        '${inactiveOrMissingSupplies.join(', ')}.',
      );
    }

    final QuerySnapshot<Map<String, dynamic>> existing = await _requirements(
      eventId,
    ).get();

    final WriteBatch batch = _firestore.batch();

    for (final QueryDocumentSnapshot<Map<String, dynamic>> document
        in existing.docs) {
      batch.delete(document.reference);
    }

    final EventMenuModel eventMenu = EventMenuModel(
      id: 'principal',
      eventId: eventId,
      menuId: menu.id,
      menuNombreSnapshot: menu.nombre,
      tipoServicioSnapshot: menu.tipoServicio,
      precioPorPersona: menu.precioPorPersona,
      invitados: invitados,
      margenSeguridad: margenSeguridad,
      ventaEstimada: invitados * menu.precioPorPersona,
      creadoPor: userId,
      actualizadoPor: userId,
      fechaCreacion: null,
      fechaActualizacion: null,
    );

    batch.set(
      _eventMenu(eventId),
      eventMenu.toMap(isNew: true),
      SetOptions(merge: true),
    );

    num totalEstimatedPurchaseCost = 0;

    for (final _RequirementAccumulator item in grouped.values) {
      final num cantidadCalculada = item.cantidadPorPersona * invitados;
      final num cantidadConMargen =
          cantidadCalculada * (1 + margenSeguridad / 100);
      final num cantidadAComprar = _roundPurchaseQuantity(
        cantidadConMargen,
        item.unidad,
      );
      final num costoEstimado =
          cantidadAComprar * item.costoUnitarioReferencial;

      totalEstimatedPurchaseCost += costoEstimado;

      final DateTime fechaSugeridaCompra = fechaEvento.subtract(
        Duration(days: item.diasCompraAntesEvento),
      );

      final DocumentReference<Map<String, dynamic>> document = _requirements(
        eventId,
      ).doc();

      final EventPurchaseRequirementModel requirement =
          EventPurchaseRequirementModel(
            id: document.id,
            eventId: eventId,
            menuId: menu.id,
            supplyId: item.supplyId,
            nombre: item.nombre,
            tipoInsumo: item.tipoInsumo,
            unidad: item.unidad,
            cantidadPorPersona: item.cantidadPorPersona,
            cantidadCalculada: cantidadCalculada,
            margenSeguridad: margenSeguridad,
            cantidadConMargen: cantidadConMargen,
            cantidadAComprar: cantidadAComprar,
            costoUnitarioReferencial: item.costoUnitarioReferencial,
            costoEstimado: costoEstimado,
            requiereFrio: item.requiereFrio,
            fechaSugeridaCompra: fechaSugeridaCompra,
            estado: AppPurchaseRequirementStatus.pendienteCompra,
            observaciones: '',
            creadoPor: userId,
            actualizadoPor: userId,
            fechaCreacion: null,
            fechaActualizacion: null,
          );

      batch.set(document, requirement.toMap(isNew: true));
    }

    batch.set(_estimatedMenuCost(eventId), <String, dynamic>{
      'eventId': eventId,
      'tipo': 'compras_menu',
      'proveedorId': '',
      'proveedorNombreSnapshot': 'Proveedores según lista de compras',
      'descripcion': 'Compras estimadas del menú ${menu.nombre}',
      'monto': totalEstimatedPurchaseCost,
      'estado': 'estimado',
      'observaciones': 'Costo generado automáticamente desde Menú y compras.',
      'creadoPor': userId,
      'actualizadoPor': userId,
      'fechaCosto': Timestamp.fromDate(fechaEvento),
      'fechaCreacion': FieldValue.serverTimestamp(),
      'fechaActualizacion': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await batch.commit();
  }

  Future<void> updateRequirementStatus({
    required String eventId,
    required String requirementId,
    required String status,
    required String userId,
  }) async {
    await _requirements(eventId).doc(requirementId).update(<String, dynamic>{
      'estado': status,
      'actualizadoPor': userId,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await _syncEstimatedMenuCost(eventId: eventId, userId: userId);
  }

  Future<void> updateRequirementDetails({
    required String eventId,
    required String requirementId,
    required num quantity,
    required num unitCost,
    required String observations,
    required String userId,
  }) async {
    if (quantity <= 0) {
      throw Exception('La cantidad a comprar debe ser mayor a cero.');
    }

    if (unitCost <= 0) {
      throw Exception('El costo unitario debe ser mayor a cero.');
    }

    await _requirements(eventId).doc(requirementId).update(<String, dynamic>{
      'cantidadAComprar': quantity,
      'costoUnitarioReferencial': unitCost,
      'costoEstimado': quantity * unitCost,
      'observaciones': observations,
      'actualizadoPor': userId,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await _syncEstimatedMenuCost(eventId: eventId, userId: userId);
  }

  Future<void> _syncEstimatedMenuCost({
    required String eventId,
    required String userId,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> requirementsSnapshot =
        await _requirements(eventId).get();

    final DocumentSnapshot<Map<String, dynamic>> eventMenuSnapshot =
        await _eventMenu(eventId).get();

    String menuName = 'menú del evento';
    DateTime fechaCosto = DateTime.now();

    if (eventMenuSnapshot.exists) {
      final EventMenuModel eventMenu = EventMenuModel.fromFirestore(
        eventMenuSnapshot,
      );

      menuName = eventMenu.menuNombreSnapshot;
    }

    final DocumentSnapshot<Map<String, dynamic>> eventSnapshot =
        await _eventReference(eventId).get();

    final Object? rawEventDate = eventSnapshot.data()?['fechaEvento'];

    if (rawEventDate is Timestamp) {
      fechaCosto = rawEventDate.toDate();
    } else if (rawEventDate is DateTime) {
      fechaCosto = rawEventDate;
    }

    num total = 0;

    for (final QueryDocumentSnapshot<Map<String, dynamic>> document
        in requirementsSnapshot.docs) {
      final EventPurchaseRequirementModel requirement =
          EventPurchaseRequirementModel.fromFirestore(document);

      if (requirement.estado == AppPurchaseRequirementStatus.cancelado) {
        continue;
      }

      total += requirement.costoEstimado;
    }

    await _estimatedMenuCost(eventId).set(<String, dynamic>{
      'eventId': eventId,
      'tipo': 'compras_menu',
      'proveedorId': '',
      'proveedorNombreSnapshot': 'Proveedores según lista de compras',
      'descripcion': 'Compras estimadas del menú $menuName',
      'monto': total,
      'estado': total <= 0 ? 'anulado' : 'estimado',
      'observaciones':
          'Costo actualizado automáticamente desde Menú y compras.',
      'actualizadoPor': userId,
      'fechaCosto': Timestamp.fromDate(fechaCosto),
      'fechaActualizacion': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  num _roundPurchaseQuantity(num value, String unit) {
    final String normalizedUnit = unit.toLowerCase().trim();

    if (normalizedUnit == AppMeasureUnit.kilogramo ||
        normalizedUnit == AppMeasureUnit.litro) {
      return math.max(0.25, (value * 4).ceil() / 4);
    }

    if (normalizedUnit == AppMeasureUnit.gramo ||
        normalizedUnit == AppMeasureUnit.mililitro) {
      return value.ceil();
    }

    return value.ceil();
  }
}

class _RequirementAccumulator {
  _RequirementAccumulator({
    required this.supplyId,
    required this.nombre,
    required this.tipoInsumo,
    required this.unidad,
    required this.costoUnitarioReferencial,
    required this.requiereFrio,
    required this.diasCompraAntesEvento,
  });

  final String supplyId;
  final String nombre;
  final String tipoInsumo;
  final String unidad;
  final num costoUnitarioReferencial;
  final bool requiereFrio;
  final int diasCompraAntesEvento;

  num cantidadPorPersona = 0;
}
