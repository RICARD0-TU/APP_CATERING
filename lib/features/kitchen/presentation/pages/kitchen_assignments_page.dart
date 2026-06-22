import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/checklists/presentation/widgets/checklist_items_section.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:catering_app/features/incidents/presentation/widgets/incident_items_section.dart';
import 'package:catering_app/features/kitchen/data/models/event_production_model.dart';
import 'package:catering_app/features/kitchen/presentation/providers/kitchen_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class KitchenAssignmentsPage extends ConsumerWidget {
  const KitchenAssignmentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<User?> authState = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(title: const BrandedAppBarTitle('Producción de cocina')),
      body: SafeArea(
        child: authState.when(
          data: (User? user) {
            if (user == null) {
              return const Center(child: Text('No hay una sesión activa.'));
            }

            final assignmentsState = ref.watch(
              kitchenAssignmentsByUserProvider(user.uid),
            );

            return assignmentsState.when(
              data: (List<EventProductionModel> assignments) {
                if (assignments.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Todavía no tienes eventos asignados a producción.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: assignments.length + 1,
                  separatorBuilder: (BuildContext context, int index) {
                    return const SizedBox(height: 12);
                  },
                  itemBuilder: (BuildContext context, int index) {
                    if (index == 0) {
                      return _KitchenSummaryCard(count: assignments.length);
                    }

                    return _KitchenAssignmentCard(
                      production: assignments[index - 1],
                    );
                  },
                );
              },
              loading: () {
                return const Center(child: CircularProgressIndicator());
              },
              error: (Object error, StackTrace stackTrace) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No se pudieron cargar tus eventos de cocina.\n$error',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              },
            );
          },
          loading: () {
            return const Center(child: CircularProgressIndicator());
          },
          error: (Object error, StackTrace stackTrace) {
            return const Center(child: Text('No se pudo validar la sesión.'));
          },
        ),
      ),
    );
  }
}

class _KitchenAssignmentCard extends ConsumerWidget {
  const _KitchenAssignmentCard({required this.production});

  final EventProductionModel production;

  Future<void> _updateStatus({
    required WidgetRef ref,
    required String status,
  }) async {
    await ref
        .read(eventProductionRepositoryProvider)
        .updateProductionStatus(
          eventId: production.eventId,
          responsableId: production.responsableId,
          status: status,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventState = ref.watch(eventByIdStreamProvider(production.eventId));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: eventState.when(
          data: (EventModel? event) {
            final String fecha = event?.fechaEvento == null
                ? 'Sin fecha'
                : DateFormat('dd/MM/yyyy').format(event!.fechaEvento!);
            final String currentStatus =
                AppKitchenStatus.values.contains(production.estado)
                ? production.estado
                : AppKitchenStatus.asignado;
            final bool canOpenLocation = production.eventId.trim().isNotEmpty;
            final String title = event?.clienteNombre ?? 'Evento no encontrado';
            final String subtitle = [
              fecha,
              '${event?.numeroInvitados ?? 0} invitados',
              AppFormatters.labelFromKey(currentStatus),
            ].join(' · ');

            return ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.12),
                child: Icon(
                  Icons.restaurant_menu,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              title: Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              subtitle: Text(subtitle),
              children: <Widget>[
                const Divider(height: 24),
                Text(
                  event?.clienteNombre ?? 'Evento no encontrado',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Fecha: $fecha'),
                Text('Invitados: ${event?.numeroInvitados ?? 0}'),
                Text('Hora despacho: ${production.horaDespacho}'),
                Text('Dirección: ${event?.direccion ?? '-'}'),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: canOpenLocation
                      ? () {
                          context.push('/events/${production.eventId}/map');
                        }
                      : null,
                  icon: const Icon(Icons.location_on_outlined),
                  label: const Text('Ver ubicación'),
                ),
                const Divider(height: 24),
                const Text(
                  'Menú',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(production.menu.isEmpty ? '-' : production.menu),
                const SizedBox(height: 12),
                const Text(
                  'Restricciones alimentarias',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  production.restricciones.isEmpty
                      ? 'Sin restricciones registradas'
                      : production.restricciones.join(', '),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: ValueKey<String>(currentStatus),
                  initialValue: currentStatus,
                  decoration: const InputDecoration(
                    labelText: 'Estado de producción',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  items: AppKitchenStatus.values.map((String status) {
                    return DropdownMenuItem<String>(
                      value: status,
                      child: Text(AppFormatters.labelFromKey(status)),
                    );
                  }).toList(),
                  onChanged: (String? value) async {
                    if (value == null) {
                      return;
                    }

                    try {
                      await _updateStatus(ref: ref, status: value);

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Estado de producción actualizado.'),
                          ),
                        );
                      }
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'No se pudo actualizar el estado: $error',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                if (production.observaciones.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Text('Observaciones: ${production.observaciones}'),
                ],
                const SizedBox(height: 16),
                IncidentItemsSection(
                  eventId: production.eventId,
                  title: 'Incidencias del evento',
                  showCreateButton: true,
                  allowStatusChange: false,
                  onCreatePressed: () {
                    final String returnTo = Uri.encodeComponent(
                      AppRoutes.kitchenAssignments,
                    );
                    context.push(
                      '/events/${production.eventId}/incidents/create?rolReporta=${AppRoles.cocina}&returnTo=$returnTo',
                    );
                  },
                ),
                const SizedBox(height: 16),
                ChecklistItemsSection(
                  eventId: production.eventId,
                  title: 'Tareas de cocina',
                  roleFilter: AppRoles.cocina,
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
            return Text('No se pudo cargar el evento: $error');
          },
        ),
      ),
    );
  }
}

class _KitchenSummaryCard extends StatelessWidget {
  const _KitchenSummaryCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            BrandLogo(size: 46, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '$count evento${count == 1 ? '' : 's'} de cocina',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Abre cada tarjeta para ver menú, estado, tareas e incidencias.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
