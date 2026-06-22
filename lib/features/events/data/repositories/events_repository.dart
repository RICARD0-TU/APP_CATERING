import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventsRepository {
  EventsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _eventsCollection {
    return _firestore.collection(AppCollections.eventos);
  }

  Stream<List<EventModel>> watchEvents() {
    return _eventsCollection
        .orderBy('fechaEvento', descending: false)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          return snapshot.docs.map(EventModel.fromFirestore).toList();
        });
  }

  Stream<EventModel?> watchEventById(String eventId) {
    return _eventsCollection.doc(eventId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> snapshot,
    ) {
      if (!snapshot.exists) {
        return null;
      }

      return EventModel.fromFirestore(snapshot);
    });
  }

  Future<EventModel?> getEventById(String eventId) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _eventsCollection.doc(eventId).get();

    if (!snapshot.exists) {
      return null;
    }

    return EventModel.fromFirestore(snapshot);
  }

  Future<String> createEvent(EventModel event) async {
    final DocumentReference<Map<String, dynamic>> document =
        await _eventsCollection.add(event.toCreateMap());

    return document.id;
  }

  Future<void> updateEvent(EventModel event) {
    return _eventsCollection.doc(event.id).update(event.toUpdateMap());
  }

  Future<void> updateEventStatus({
    required String eventId,
    required String status,
  }) {
    return _eventsCollection.doc(eventId).update(<String, dynamic>{
      'estado': status,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteEvent(String eventId) {
    return _eventsCollection.doc(eventId).delete();
  }
}
