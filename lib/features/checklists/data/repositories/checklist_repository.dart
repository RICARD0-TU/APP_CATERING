import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/checklists/data/models/checklist_item_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChecklistRepository {
  ChecklistRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _checklistCollection(
    String eventId,
  ) {
    return _firestore
        .collection(AppCollections.eventos)
        .doc(eventId)
        .collection(AppCollections.checklist);
  }

  Stream<List<ChecklistItemModel>> watchChecklistByEvent(
    String eventId, {
    String? roleFilter,
  }) {
    Query<Map<String, dynamic>> query = _checklistCollection(eventId);

    if (roleFilter != null && roleFilter.trim().isNotEmpty) {
      query = query.where('rolAsignado', isEqualTo: roleFilter.trim());
    }

    return query.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<ChecklistItemModel> items = snapshot.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
        return ChecklistItemModel.fromFirestore(document, eventId: eventId);
      }).toList();

      items.sort((ChecklistItemModel first, ChecklistItemModel second) {
        final int etapaCompare = first.etapa.compareTo(second.etapa);
        if (etapaCompare != 0) {
          return etapaCompare;
        }

        return first.prioridad.compareTo(second.prioridad);
      });

      return items;
    });
  }

  Future<void> createChecklistItem(ChecklistItemModel item) async {
    await _checklistCollection(item.eventId).add(item.toCreateMap());
  }

  Future<void> updateChecklistStatus({
    required String eventId,
    required String itemId,
    required String status,
    required String updatedBy,
  }) async {
    final bool completed = status == AppChecklistStatus.completada;

    await _checklistCollection(eventId).doc(itemId).update(<String, dynamic>{
      'estado': status,
      'completadoPor': completed ? updatedBy : '',
      'fechaCompletado': completed ? FieldValue.serverTimestamp() : null,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteChecklistItem({
    required String eventId,
    required String itemId,
  }) async {
    await _checklistCollection(eventId).doc(itemId).delete();
  }
}
