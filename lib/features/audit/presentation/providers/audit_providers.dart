import 'package:catering_app/features/audit/data/models/audit_log_model.dart';
import 'package:catering_app/features/audit/data/repositories/audit_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<AuditRepository> auditRepositoryProvider =
    Provider<AuditRepository>((Ref ref) {
      return AuditRepository();
    });

final eventAuditByEventProvider =
    StreamProvider.family<List<AuditLogModel>, String>((
      Ref ref,
      String eventId,
    ) {
      final AuditRepository repository = ref.watch(auditRepositoryProvider);

      return repository.watchAuditByEvent(eventId);
    });
