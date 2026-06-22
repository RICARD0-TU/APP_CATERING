import 'package:catering_app/features/reports/data/models/admin_report_summary_model.dart';
import 'package:catering_app/features/reports/data/repositories/admin_reports_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<AdminReportsRepository> adminReportsRepositoryProvider =
    Provider<AdminReportsRepository>((Ref ref) {
      return AdminReportsRepository();
    });

final adminReportSummaryProvider = FutureProvider<AdminReportSummaryModel>((
  Ref ref,
) {
  final AdminReportsRepository repository = ref.watch(
    adminReportsRepositoryProvider,
  );

  return repository.getAdminSummary();
});
