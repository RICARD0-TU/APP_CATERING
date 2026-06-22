import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/data/repositories/events_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<EventsRepository> eventsRepositoryProvider =
    Provider<EventsRepository>((Ref ref) {
      return EventsRepository();
    });

final StreamProvider<List<EventModel>> eventsStreamProvider =
    StreamProvider<List<EventModel>>((Ref ref) {
      final EventsRepository repository = ref.watch(eventsRepositoryProvider);
      return repository.watchEvents();
    });

final eventByIdStreamProvider = StreamProvider.family<EventModel?, String>((
  Ref ref,
  String eventId,
) {
  final EventsRepository repository = ref.watch(eventsRepositoryProvider);
  return repository.watchEventById(eventId);
});
