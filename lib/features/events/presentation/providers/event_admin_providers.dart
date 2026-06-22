import 'package:catering_app/features/audit/presentation/providers/audit_providers.dart';
import 'package:catering_app/features/events/data/repositories/event_admin_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<EventAdminRepository> eventAdminRepositoryProvider =
    Provider<EventAdminRepository>((Ref ref) {
      return EventAdminRepository(
        auditRepository: ref.watch(auditRepositoryProvider),
      );
    });
