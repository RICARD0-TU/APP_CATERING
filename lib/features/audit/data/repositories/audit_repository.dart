import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/audit/data/models/audit_log_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuditRepository {
  AuditRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _globalAuditCollection() {
    return _firestore.collection(AppCollections.auditoria);
  }

  CollectionReference<Map<String, dynamic>> _eventAuditCollection(
    String eventId,
  ) {
    return _firestore
        .collection(AppCollections.eventos)
        .doc(eventId)
        .collection(AppCollections.auditoria);
  }

  Stream<List<AuditLogModel>> watchAuditByEvent(String eventId) {
    return _eventAuditCollection(eventId).snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<AuditLogModel> logs = snapshot.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
        return AuditLogModel.fromFirestore(document);
      }).toList();

      logs.sort((AuditLogModel first, AuditLogModel second) {
        final DateTime firstDate =
            first.fecha ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime secondDate =
            second.fecha ?? DateTime.fromMillisecondsSinceEpoch(0);

        return secondDate.compareTo(firstDate);
      });

      return logs;
    });
  }

  Future<void> registerEventAudit({
    required String eventId,
    required String modulo,
    required String accion,
    required String descripcion,
    required String usuarioId,
    Map<String, dynamic> metadata = const <String, dynamic>{},
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> globalDocument =
        _globalAuditCollection().doc();

    final DocumentReference<Map<String, dynamic>> eventDocument =
        _eventAuditCollection(eventId).doc(globalDocument.id);

    final Map<String, dynamic> data = <String, dynamic>{
      'eventId': eventId,
      'modulo': modulo,
      'accion': accion,
      'descripcion': descripcion,
      'usuarioId': usuarioId,
      'metadata': metadata,
      'fecha': FieldValue.serverTimestamp(),
    };

    batch.set(globalDocument, data);
    batch.set(eventDocument, data);

    await batch.commit();
  }
}
