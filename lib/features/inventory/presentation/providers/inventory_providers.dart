import 'package:catering_app/features/inventory/data/models/event_inventory_item_model.dart';
import 'package:catering_app/features/inventory/data/repositories/event_inventory_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<EventInventoryRepository> eventInventoryRepositoryProvider =
    Provider<EventInventoryRepository>((Ref ref) {
      return EventInventoryRepository();
    });

final eventInventoryByEventProvider =
    StreamProvider.family<List<EventInventoryItemModel>, String>((
      Ref ref,
      String eventId,
    ) {
      final EventInventoryRepository repository = ref.watch(
        eventInventoryRepositoryProvider,
      );

      return repository.watchInventoryByEvent(eventId);
    });

final inventoryItemByIdProvider =
    FutureProvider.family<EventInventoryItemModel?, String>((
      Ref ref,
      String compositeKey,
    ) {
      final List<String> parts = compositeKey.split('|');

      if (parts.length != 2) {
        return null;
      }

      final EventInventoryRepository repository = ref.watch(
        eventInventoryRepositoryProvider,
      );

      return repository.getInventoryItemById(
        eventId: parts[0],
        itemId: parts[1],
      );
    });
