import 'package:catering_app/features/purchases/data/models/event_purchase_model.dart';
import 'package:catering_app/features/purchases/data/repositories/event_purchases_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final eventPurchasesRepositoryProvider = Provider<EventPurchasesRepository>((
  Ref ref,
) {
  return EventPurchasesRepository();
});

final eventPurchasesProvider =
    StreamProvider.family<List<EventPurchaseModel>, String>((
      Ref ref,
      String eventId,
    ) {
      return ref
          .watch(eventPurchasesRepositoryProvider)
          .watchPurchases(eventId);
    });
