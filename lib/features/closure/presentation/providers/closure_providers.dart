import 'package:catering_app/features/closure/data/models/event_closure_summary_model.dart';
import 'package:catering_app/features/closure/data/repositories/event_closure_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<EventClosureRepository> eventClosureRepositoryProvider =
    Provider<EventClosureRepository>((Ref ref) {
      return EventClosureRepository();
    });

final eventClosureSummaryProvider =
    FutureProvider.family<EventClosureSummaryModel, String>((
      Ref ref,
      String eventId,
    ) {
      final EventClosureRepository repository = ref.watch(
        eventClosureRepositoryProvider,
      );

      return repository.validateClosure(eventId);
    });
