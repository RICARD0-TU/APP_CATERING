import 'package:catering_app/features/logistics/data/models/event_logistics_model.dart';
import 'package:catering_app/features/logistics/data/repositories/event_logistics_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<EventLogisticsRepository> eventLogisticsRepositoryProvider =
    Provider<EventLogisticsRepository>((Ref ref) {
      return EventLogisticsRepository();
    });

final eventLogisticsByEventProvider =
    StreamProvider.family<EventLogisticsModel?, String>((
      Ref ref,
      String eventId,
    ) {
      final EventLogisticsRepository repository = ref.watch(
        eventLogisticsRepositoryProvider,
      );

      return repository.watchLogisticsByEvent(eventId);
    });
