import 'package:catering_app/features/documents/data/models/document_lookup_result_model.dart';
import 'package:catering_app/features/documents/data/repositories/document_lookup_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<DocumentLookupRepository> documentLookupRepositoryProvider =
    Provider<DocumentLookupRepository>((Ref ref) {
      return DocumentLookupRepository();
    });

final recentDocumentValidationsProvider =
    StreamProvider<List<DocumentLookupResultModel>>((Ref ref) {
      final DocumentLookupRepository repository = ref.watch(
        documentLookupRepositoryProvider,
      );

      return repository.watchRecentValidations();
    });
