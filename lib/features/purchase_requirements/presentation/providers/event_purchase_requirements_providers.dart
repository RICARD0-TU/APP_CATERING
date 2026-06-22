import 'package:catering_app/features/purchase_requirements/data/models/event_menu_model.dart';
import 'package:catering_app/features/purchase_requirements/data/models/event_purchase_requirement_model.dart';
import 'package:catering_app/features/purchase_requirements/data/models/purchase_event_info_model.dart';
import 'package:catering_app/features/purchase_requirements/data/repositories/event_purchase_requirements_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final eventPurchaseRequirementsRepositoryProvider =
    Provider<EventPurchaseRequirementsRepository>((Ref ref) {
      return EventPurchaseRequirementsRepository();
    });

final purchaseEventInfoProvider =
    StreamProvider.family<PurchaseEventInfoModel?, String>((
      Ref ref,
      String eventId,
    ) {
      return ref
          .watch(eventPurchaseRequirementsRepositoryProvider)
          .watchEventInfo(eventId);
    });

final eventMenuProvider = StreamProvider.family<EventMenuModel?, String>((
  Ref ref,
  String eventId,
) {
  return ref
      .watch(eventPurchaseRequirementsRepositoryProvider)
      .watchEventMenu(eventId);
});

final eventPurchaseRequirementsProvider =
    StreamProvider.family<List<EventPurchaseRequirementModel>, String>((
      Ref ref,
      String eventId,
    ) {
      return ref
          .watch(eventPurchaseRequirementsRepositoryProvider)
          .watchRequirements(eventId);
    });
