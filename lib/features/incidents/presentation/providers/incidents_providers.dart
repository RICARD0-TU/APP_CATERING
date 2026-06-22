import 'package:catering_app/features/incidents/data/models/incident_model.dart';
import 'package:catering_app/features/incidents/data/repositories/incidents_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<IncidentsRepository> incidentsRepositoryProvider =
    Provider<IncidentsRepository>((Ref ref) {
      return IncidentsRepository();
    });

final incidentsByEventProvider =
    StreamProvider.family<List<IncidentModel>, String>((
      Ref ref,
      String eventId,
    ) {
      final IncidentsRepository repository = ref.watch(
        incidentsRepositoryProvider,
      );

      return repository.watchIncidentsByEvent(eventId);
    });
