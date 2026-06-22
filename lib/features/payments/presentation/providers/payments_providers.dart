import 'package:catering_app/features/payments/data/models/event_payment_model.dart';
import 'package:catering_app/features/payments/data/repositories/event_payments_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<EventPaymentsRepository> eventPaymentsRepositoryProvider =
    Provider<EventPaymentsRepository>((Ref ref) {
      return EventPaymentsRepository();
    });

final eventPaymentsByEventProvider =
    StreamProvider.family<List<EventPaymentModel>, String>((
      Ref ref,
      String eventId,
    ) {
      final EventPaymentsRepository repository = ref.watch(
        eventPaymentsRepositoryProvider,
      );

      return repository.watchPaymentsByEvent(eventId);
    });
