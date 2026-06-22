import 'package:catering_app/features/closure/data/models/event_closure_summary_model.dart';
import 'package:catering_app/features/closure/presentation/providers/closure_providers.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventClosureSection extends ConsumerWidget {
  const EventClosureSection({required this.event, super.key});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryState = ref.watch(eventClosureSummaryProvider(event.id));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: summaryState.when(
          data: (EventClosureSummaryModel summary) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Cierre operativo',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Ver cierre',
                      onPressed: () {
                        context.push('/events/${event.id}/closure');
                      },
                      icon: const Icon(Icons.fact_check_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(summary.bloqueoPrincipal),
                const SizedBox(height: 8),
                Text(
                  'Tareas: ${summary.tareasCompletadas}/${summary.totalTareas} completadas',
                ),
                Text('Incidencias abiertas: ${summary.incidenciasAbiertas}'),
                Text('Inventario observado: ${summary.inventarioObservado}'),
                Text(
                  'Neto de pagos: S/ ${summary.netoPagos.toStringAsFixed(2)}',
                ),
              ],
            );
          },
          loading: () {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            );
          },
          error: (Object error, StackTrace stackTrace) {
            return Text('No se pudo validar cierre: $error');
          },
        ),
      ),
    );
  }
}
