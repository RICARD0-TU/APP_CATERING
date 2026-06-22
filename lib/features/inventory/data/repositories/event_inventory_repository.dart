import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/inventory/data/models/event_inventory_item_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventInventoryRepository {
  EventInventoryRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _inventoryCollection(
    String eventId,
  ) {
    return _firestore
        .collection(AppCollections.eventos)
        .doc(eventId)
        .collection(AppCollections.inventario);
  }

  Stream<List<EventInventoryItemModel>> watchInventoryByEvent(String eventId) {
    return _inventoryCollection(eventId).snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<EventInventoryItemModel> items = snapshot.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
        return EventInventoryItemModel.fromFirestore(
          document,
          eventId: eventId,
        );
      }).toList();

      items.sort((
        EventInventoryItemModel first,
        EventInventoryItemModel second,
      ) {
        final int categoryCompare = first.categoria.compareTo(second.categoria);

        if (categoryCompare != 0) {
          return categoryCompare;
        }

        return first.nombre.compareTo(second.nombre);
      });

      return items;
    });
  }

  Future<EventInventoryItemModel?> getInventoryItemById({
    required String eventId,
    required String itemId,
  }) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _inventoryCollection(eventId).doc(itemId).get();

    if (!snapshot.exists) {
      return null;
    }

    return EventInventoryItemModel.fromFirestore(snapshot, eventId: eventId);
  }

  Future<void> createInventoryItem({
    required EventInventoryItemModel item,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> itemDocument =
        _inventoryCollection(item.eventId).doc();

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(item.eventId);

    batch.set(itemDocument, item.toSaveMap(isNew: true));

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updateInventoryItem({
    required EventInventoryItemModel item,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> itemDocument =
        _inventoryCollection(item.eventId).doc(item.id);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(item.eventId);

    batch.set(
      itemDocument,
      item.toSaveMap(isNew: false),
      SetOptions(merge: true),
    );

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updateInventoryStatus({
    required String eventId,
    required String itemId,
    required String status,
    required String updatedBy,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> itemDocument =
        _inventoryCollection(eventId).doc(itemId);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    batch.update(itemDocument, <String, dynamic>{
      'estado': status,
      'actualizadoPor': updatedBy,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> deleteInventoryItem({
    required String eventId,
    required String itemId,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> itemDocument =
        _inventoryCollection(eventId).doc(itemId);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    batch.delete(itemDocument);

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
