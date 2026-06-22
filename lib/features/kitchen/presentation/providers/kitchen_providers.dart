import 'package:catering_app/features/kitchen/data/models/event_production_model.dart';
import 'package:catering_app/features/kitchen/data/repositories/event_production_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<EventProductionRepository> eventProductionRepositoryProvider =
    Provider<EventProductionRepository>((Ref ref) {
      return EventProductionRepository();
    });

final eventProductionByEventProvider =
    StreamProvider.family<EventProductionModel?, String>((
      Ref ref,
      String eventId,
    ) {
      final EventProductionRepository repository = ref.watch(
        eventProductionRepositoryProvider,
      );

      return repository.watchProductionByEvent(eventId);
    });

final kitchenAssignmentsByUserProvider =
    StreamProvider.family<List<EventProductionModel>, String>((
      Ref ref,
      String userId,
    ) {
      final EventProductionRepository repository = ref.watch(
        eventProductionRepositoryProvider,
      );

      return repository.watchAssignmentsByKitchenUser(userId);
    });
