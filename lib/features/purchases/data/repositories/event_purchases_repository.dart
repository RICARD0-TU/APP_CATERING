import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/purchases/data/models/event_purchase_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventPurchasesRepository {
  EventPurchasesRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _eventReference(String eventId) {
    return _firestore.collection(AppCollections.eventos).doc(eventId);
  }

  CollectionReference<Map<String, dynamic>> _purchases(String eventId) {
    return _eventReference(eventId).collection(AppCollections.compras);
  }

  CollectionReference<Map<String, dynamic>> _requirements(String eventId) {
    return _eventReference(
      eventId,
    ).collection(AppCollections.requerimientosCompra);
  }

  DocumentReference<Map<String, dynamic>> _realMenuCost(String eventId) {
    return _eventReference(
      eventId,
    ).collection(AppCollections.costos).doc('compras_menu_reales');
  }

  Stream<List<EventPurchaseModel>> watchPurchases(String eventId) {
    return _purchases(eventId)
        .orderBy('fechaCompra', descending: true)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          return snapshot.docs.map(EventPurchaseModel.fromFirestore).toList();
        });
  }

  Future<void> createPurchase({
    required EventPurchaseModel purchase,
    required String userId,
  }) async {
    if (purchase.items.isEmpty) {
      throw Exception('La compra debe tener al menos un insumo.');
    }

    if (purchase.proveedorNombre.trim().isEmpty) {
      throw Exception('Ingresa el proveedor o lugar de compra.');
    }

    final DocumentReference<Map<String, dynamic>> purchaseDocument = _purchases(
      purchase.eventId,
    ).doc();

    final WriteBatch batch = _firestore.batch();

    final EventPurchaseModel purchaseToSave = EventPurchaseModel(
      id: purchaseDocument.id,
      eventId: purchase.eventId,
      proveedorNombre: purchase.proveedorNombre,
      fechaCompra: purchase.fechaCompra,
      estado: purchase.estado,
      totalEstimado: purchase.totalEstimado,
      totalReal: purchase.totalReal,
      items: purchase.items,
      observaciones: purchase.observaciones,
      creadoPor: userId,
      actualizadoPor: userId,
      fechaCreacion: null,
      fechaActualizacion: null,
    );

    batch.set(purchaseDocument, purchaseToSave.toMap(isNew: true));

    for (final EventPurchaseItemModel item in purchase.items) {
      if (item.requirementId.trim().isEmpty) {
        continue;
      }

      final String nextRequirementStatus =
          item.estadoRecepcion == AppPurchaseReceptionStatus.noRecibido
          ? AppPurchaseRequirementStatus.pendienteCompra
          : AppPurchaseRequirementStatus.recibido;

      batch.update(
        _requirements(purchase.eventId).doc(item.requirementId),
        <String, dynamic>{
          'estado': nextRequirementStatus,
          'cantidadAComprar': item.cantidadComprada,
          'costoUnitarioReferencial': item.costoUnitarioReal,
          'costoEstimado': item.subtotalReal,
          'observaciones': item.observaciones,
          'actualizadoPor': userId,
          'fechaActualizacion': FieldValue.serverTimestamp(),
        },
      );
    }

    await batch.commit();

    await syncRealMenuCost(eventId: purchase.eventId, userId: userId);
  }

  Future<void> cancelPurchase({
    required String eventId,
    required String purchaseId,
    required String userId,
  }) async {
    await _purchases(eventId).doc(purchaseId).update(<String, dynamic>{
      'estado': AppEventPurchaseStatus.anulado,
      'actualizadoPor': userId,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await syncRealMenuCost(eventId: eventId, userId: userId);
  }

  Future<void> syncRealMenuCost({
    required String eventId,
    required String userId,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _purchases(
      eventId,
    ).get();

    num totalReal = 0;

    for (final QueryDocumentSnapshot<Map<String, dynamic>> document
        in snapshot.docs) {
      final EventPurchaseModel purchase = EventPurchaseModel.fromFirestore(
        document,
      );

      if (purchase.estado == AppEventPurchaseStatus.anulado) {
        continue;
      }

      totalReal += purchase.totalReal;
    }

    await _realMenuCost(eventId).set(<String, dynamic>{
      'eventId': eventId,
      'tipo': 'compras_menu_reales',
      'proveedorId': '',
      'proveedorNombreSnapshot': 'Compras registradas',
      'descripcion': 'Costo real de compras para el menú del evento',
      'monto': totalReal,
      'estado': totalReal <= 0 ? 'anulado' : 'registrado',
      'observaciones':
          'Costo real actualizado automáticamente desde compras y recepción.',
      'actualizadoPor': userId,
      'fechaCosto': Timestamp.now(),
      'fechaActualizacion': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
