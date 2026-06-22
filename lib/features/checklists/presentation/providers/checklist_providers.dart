import 'package:catering_app/features/checklists/data/models/checklist_item_model.dart';
import 'package:catering_app/features/checklists/data/repositories/checklist_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<ChecklistRepository> checklistRepositoryProvider =
    Provider<ChecklistRepository>((Ref ref) {
      return ChecklistRepository();
    });

final checklistByEventProvider =
    StreamProvider.family<List<ChecklistItemModel>, String>((
      Ref ref,
      String eventId,
    ) {
      final ChecklistRepository repository = ref.watch(
        checklistRepositoryProvider,
      );

      return repository.watchChecklistByEvent(eventId);
    });

class ChecklistQuery {
  const ChecklistQuery({required this.eventId, this.roleFilter});

  final String eventId;
  final String? roleFilter;

  @override
  bool operator ==(Object other) {
    return other is ChecklistQuery &&
        other.eventId == eventId &&
        other.roleFilter == roleFilter;
  }

  @override
  int get hashCode {
    return Object.hash(eventId, roleFilter);
  }
}

final filteredChecklistByEventProvider =
    StreamProvider.family<List<ChecklistItemModel>, ChecklistQuery>((
      Ref ref,
      ChecklistQuery query,
    ) {
      final ChecklistRepository repository = ref.watch(
        checklistRepositoryProvider,
      );

      return repository.watchChecklistByEvent(
        query.eventId,
        roleFilter: query.roleFilter,
      );
    });
