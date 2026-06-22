import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/payments/data/models/event_payment_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventPaymentsRepository {
  EventPaymentsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _paymentsCollection(
    String eventId,
  ) {
    return _firestore
        .collection(AppCollections.eventos)
        .doc(eventId)
        .collection(AppCollections.pagos);
  }

  Stream<List<EventPaymentModel>> watchPaymentsByEvent(String eventId) {
    return _paymentsCollection(eventId).snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<EventPaymentModel> payments = snapshot.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
        return EventPaymentModel.fromFirestore(document, eventId: eventId);
      }).toList();

      payments.sort((EventPaymentModel first, EventPaymentModel second) {
        final DateTime firstDate =
            first.fechaPago ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime secondDate =
            second.fechaPago ?? DateTime.fromMillisecondsSinceEpoch(0);

        return secondDate.compareTo(firstDate);
      });

      return payments;
    });
  }

  Future<void> createPayment({required EventPaymentModel payment}) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> paymentDocument =
        _paymentsCollection(payment.eventId).doc();

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(payment.eventId);

    batch.set(paymentDocument, payment.toCreateMap());

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updatePaymentStatus({
    required String eventId,
    required String paymentId,
    required String status,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> paymentDocument =
        _paymentsCollection(eventId).doc(paymentId);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    batch.update(paymentDocument, <String, dynamic>{
      'estado': status,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> deletePayment({
    required String eventId,
    required String paymentId,
  }) async {
    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> paymentDocument =
        _paymentsCollection(eventId).doc(paymentId);

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    batch.delete(paymentDocument);

    batch.update(eventDocument, <String, dynamic>{
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
