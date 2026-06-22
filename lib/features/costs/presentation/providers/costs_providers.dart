import 'package:catering_app/features/costs/data/models/event_cost_model.dart';
import 'package:catering_app/features/costs/data/repositories/event_costs_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<EventCostsRepository> eventCostsRepositoryProvider =
    Provider<EventCostsRepository>((Ref ref) {
      return EventCostsRepository();
    });

final eventCostsByEventProvider =
    StreamProvider.family<List<EventCostModel>, String>((
      Ref ref,
      String eventId,
    ) {
      final EventCostsRepository repository = ref.watch(
        eventCostsRepositoryProvider,
      );

      return repository.watchCostsByEvent(eventId);
    });

final eventCostByIdProvider = FutureProvider.family<EventCostModel?, String>((
  Ref ref,
  String compositeKey,
) {
  final List<String> parts = compositeKey.split('|');

  if (parts.length != 2) {
    return null;
  }

  final EventCostsRepository repository = ref.watch(
    eventCostsRepositoryProvider,
  );

  return repository.getCostById(eventId: parts[0], costId: parts[1]);
});
