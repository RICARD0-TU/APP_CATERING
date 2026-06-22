import 'package:catering_app/features/staff/data/models/event_staff_model.dart';
import 'package:catering_app/features/staff/data/repositories/event_staff_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<EventStaffRepository> eventStaffRepositoryProvider =
    Provider<EventStaffRepository>((Ref ref) {
      return EventStaffRepository();
    });

final eventStaffStreamProvider =
    StreamProvider.family<List<EventStaffModel>, String>((
      Ref ref,
      String eventId,
    ) {
      final EventStaffRepository repository = ref.watch(
        eventStaffRepositoryProvider,
      );

      return repository.watchStaffByEvent(eventId);
    });

final staffAssignmentsByUserProvider =
    StreamProvider.family<List<EventStaffModel>, String>((
      Ref ref,
      String userId,
    ) {
      final EventStaffRepository repository = ref.watch(
        eventStaffRepositoryProvider,
      );

      return repository.watchAssignmentsByUser(userId);
    });
