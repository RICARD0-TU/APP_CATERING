import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/checklists/presentation/widgets/checklist_items_section.dart';
import 'package:catering_app/features/audit/presentation/widgets/event_audit_section.dart';
import 'package:catering_app/features/closure/presentation/widgets/event_closure_section.dart';
import 'package:catering_app/features/costs/presentation/widgets/event_profitability_section.dart';
import 'package:catering_app/features/purchase_requirements/presentation/widgets/event_menu_planning_section.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:catering_app/features/incidents/presentation/widgets/incident_items_section.dart';
import 'package:catering_app/features/inventory/presentation/widgets/event_inventory_section.dart';
import 'package:catering_app/features/kitchen/data/models/event_production_model.dart';
import 'package:catering_app/features/kitchen/presentation/providers/kitchen_providers.dart';
import 'package:catering_app/features/logistics/presentation/widgets/event_logistics_section.dart';
import 'package:catering_app/features/payments/presentation/widgets/event_payments_section.dart';
import 'package:catering_app/features/staff/data/models/event_staff_model.dart';
import 'package:catering_app/features/staff/presentation/providers/staff_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class EventDetailPage extends ConsumerWidget {
  const EventDetailPage({required this.eventId, super.key});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<EventModel?> eventState = ref.watch(
      eventByIdStreamProvider(eventId),
    );

    return Scaffold(
      appBar: AppBar(title: const BrandedAppBarTitle('Detalle del evento')),
      body: SafeArea(
        child: eventState.when(
          data: (EventModel? event) {
            if (event == null) {
              return const Center(
                child: Text('El evento no existe o fue eliminado.'),
              );
            }

            return _EventDetailContent(event: event);
          },
          loading: () {
            return const Center(child: CircularProgressIndicator());
          },
          error: (Object error, StackTrace stackTrace) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudo cargar el evento.\n$error',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EventDetailContent extends ConsumerStatefulWidget {
  const _EventDetailContent({required this.event});

  final EventModel event;

  @override
  ConsumerState<_EventDetailContent> createState() =>
      _EventDetailContentState();
}

class _EventDetailContentState extends ConsumerState<_EventDetailContent> {
  bool _isUpdatingStatus = false;
  bool _isDeleting = false;
  String _activeSection = 'resumen';

  Future<void> _changeStatus(String status) async {
    setState(() {
      _isUpdatingStatus = true;
    });

    try {
      await ref
          .read(eventsRepositoryProvider)
          .updateEventStatus(eventId: widget.event.id, status: status);

      _showMessage('Estado actualizado.');
    } catch (error) {
      _showMessage('No se pudo actualizar el estado: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingStatus = false;
        });
      }
    }
  }

  Future<void> _deleteEvent() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Eliminar evento'),
          content: const Text(
            'Esta acción eliminará el evento. ¿Deseas continuar?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      await ref.read(eventsRepositoryProvider).deleteEvent(widget.event.id);

      if (!mounted) {
        return;
      }

      _showMessage('Evento eliminado.');
      context.go(AppRoutes.events);
    } catch (error) {
      _showMessage('No se pudo eliminar el evento: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final EventModel event = widget.event;
    final String fecha = event.fechaEvento == null
        ? 'Sin fecha'
        : DateFormat('dd/MM/yyyy').format(event.fechaEvento!);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  event.clienteNombre,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    Chip(
                      avatar: const Icon(Icons.event_outlined, size: 16),
                      label: Text(
                        event.tipoEvento.isEmpty
                            ? 'Sin tipo'
                            : event.tipoEvento,
                      ),
                    ),
                    Chip(
                      avatar: const Icon(Icons.calendar_today, size: 16),
                      label: Text(fecha),
                    ),
                    Chip(
                      avatar: const Icon(Icons.flag_outlined, size: 16),
                      label: Text(AppFormatters.labelFromKey(event.estado)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _QuickStat(
                        icon: Icons.groups_outlined,
                        label: 'Invitados',
                        value: event.numeroInvitados.toString(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickStat(
                        icon: Icons.schedule,
                        label: 'Servicio',
                        value: event.horaServicio.isEmpty
                            ? '-'
                            : event.horaServicio,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickStat(
                        icon: Icons.location_on_outlined,
                        label: 'Ruta',
                        value: event.latitud != null && event.longitud != null
                            ? 'Con coords'
                            : 'Dirección',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: ValueKey<String>(event.estado),
                  initialValue: event.estado,
                  decoration: const InputDecoration(
                    labelText: 'Estado del evento',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  items: AppEventStatus.values.map((String status) {
                    return DropdownMenuItem<String>(
                      value: status,
                      child: Text(AppFormatters.labelFromKey(status)),
                    );
                  }).toList(),
                  onChanged: _isUpdatingStatus
                      ? null
                      : (String? value) {
                          if (value == null) {
                            return;
                          }

                          _changeStatus(value);
                        },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    context.push('/events/${event.id}/map');
                  },
                  icon: const Icon(Icons.location_on_outlined),
                  label: const Text('Ver ubicación'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          context.push('/events/${event.id}/edit');
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar evento'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          context.push('/events/${event.id}/closure');
                        },
                        icon: const Icon(Icons.task_alt),
                        label: const Text('Cierre'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _SectionChip(
              icon: Icons.info_outline,
              label: 'Resumen',
              selected: _activeSection == 'resumen',
              onSelected: () {
                setState(() {
                  _activeSection = 'resumen';
                });
              },
            ),
            _SectionChip(
              icon: Icons.task_alt,
              label: 'Operación',
              selected: _activeSection == 'operacion',
              onSelected: () {
                setState(() {
                  _activeSection = 'operacion';
                });
              },
            ),
            _SectionChip(
              icon: Icons.inventory_2_outlined,
              label: 'Recursos',
              selected: _activeSection == 'recursos',
              onSelected: () {
                setState(() {
                  _activeSection = 'recursos';
                });
              },
            ),
            _SectionChip(
              icon: Icons.payments_outlined,
              label: 'Finanzas',
              selected: _activeSection == 'finanzas',
              onSelected: () {
                setState(() {
                  _activeSection = 'finanzas';
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        ..._buildActiveSection(event, fecha),
      ],
    );
  }

  List<Widget> _buildActiveSection(EventModel event, String fecha) {
    if (_activeSection == 'operacion') {
      return <Widget>[
        ChecklistItemsSection(
          eventId: event.id,
          title: 'Checklist del evento',
          showCreateButton: true,
          onCreatePressed: () {
            context.push('/events/${event.id}/checklist/create');
          },
        ),
        const SizedBox(height: 16),
        IncidentItemsSection(
          eventId: event.id,
          title: 'Incidencias del evento',
          showCreateButton: true,
          allowStatusChange: true,
          onCreatePressed: () {
            final String returnTo = Uri.encodeComponent('/events/${event.id}');
            context.push(
              '/events/${event.id}/incidents/create?rolReporta=${AppRoles.admin}&returnTo=$returnTo',
            );
          },
        ),
        const SizedBox(height: 16),
        _EventKitchenSection(event: event),
        const SizedBox(height: 16),
        _EventStaffSection(eventId: event.id),
      ];
    }

    if (_activeSection == 'recursos') {
      return <Widget>[
        EventLogisticsSection(event: event),
        const SizedBox(height: 16),
        EventInventorySection(event: event),
        const SizedBox(height: 16),
        EventClosureSection(event: event),
      ];
    }

    if (_activeSection == 'finanzas') {
      return <Widget>[
        EventPaymentsSection(event: event),
        const SizedBox(height: 16),
        EventMenuPlanningSection(eventId: event.id),
        const SizedBox(height: 12),
        EventProfitabilitySection(event: event),
        const SizedBox(height: 16),
        EventAuditSection(eventId: event.id),
      ];
    }

    return <Widget>[
      _InfoCard(
        title: 'Cliente',
        items: <_InfoItem>[
          _InfoItem('Nombre', event.clienteNombre),
          _InfoItem('Teléfono', event.clienteTelefono),
        ],
      ),
      const SizedBox(height: 16),
      _InfoCard(
        title: 'Datos operativos',
        items: <_InfoItem>[
          _InfoItem('Fecha', fecha),
          _InfoItem('Tipo de evento', event.tipoEvento),
          _InfoItem('Invitados', event.numeroInvitados.toString()),
          _InfoItem('Dirección', event.direccion),
        ],
      ),
      const SizedBox(height: 16),
      _InfoCard(
        title: 'Horarios',
        items: <_InfoItem>[
          _InfoItem('Montaje', event.horaMontaje),
          _InfoItem('Servicio', event.horaServicio),
          _InfoItem('Desmontaje', event.horaDesmontaje),
        ],
      ),
      const SizedBox(height: 16),
      _InfoCard(
        title: 'Menú y restricciones',
        items: <_InfoItem>[
          _InfoItem('Menú general', event.menuGeneral),
          _InfoItem(
            'Restricciones',
            event.restricciones.isEmpty
                ? 'Sin restricciones registradas'
                : event.restricciones.join(', '),
          ),
        ],
      ),
      const SizedBox(height: 16),
      _InfoCard(
        title: 'Observaciones internas',
        items: <_InfoItem>[
          _InfoItem(
            'Observaciones',
            event.observacionesInternas.isEmpty
                ? 'Sin observaciones'
                : event.observacionesInternas,
          ),
        ],
      ),
      const SizedBox(height: 24),
      OutlinedButton.icon(
        onPressed: _isDeleting ? null : _deleteEvent,
        icon: _isDeleting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.delete_outline),
        label: Text(_isDeleting ? 'Eliminando...' : 'Eliminar evento'),
      ),
    ];
  }
}

class _SectionChip extends StatelessWidget {
  const _SectionChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        onSelected();
      },
    );
  }
}

class _QuickStat extends StatelessWidget {
  const _QuickStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD8DEE9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _EventKitchenSection extends ConsumerWidget {
  const _EventKitchenSection({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productionState = ref.watch(eventProductionByEventProvider(event.id));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: productionState.when(
          data: (EventProductionModel? production) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Cocina / Producción',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Asignar cocina',
                      onPressed: () {
                        context.push('/events/${event.id}/kitchen/assign');
                      },
                      icon: const Icon(Icons.restaurant),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (production == null)
                  const Text(
                    'Este evento todavía no tiene responsable de cocina.',
                  )
                else ...<Widget>[
                  Text('Responsable: ${production.responsableNombre}'),
                  Text(
                    'Estado: ${AppFormatters.labelFromKey(production.estado)}',
                  ),
                  Text('Hora de despacho: ${production.horaDespacho}'),
                  if (production.observaciones.isNotEmpty)
                    Text('Observaciones: ${production.observaciones}'),
                ],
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
            return Text('No se pudo cargar cocina: $error');
          },
        ),
      ),
    );
  }
}

class _EventStaffSection extends ConsumerWidget {
  const _EventStaffSection({required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffState = ref.watch(eventStaffStreamProvider(eventId));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: staffState.when(
          data: (List<EventStaffModel> staffList) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Staff asignado',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Asignar staff',
                      onPressed: () {
                        context.push('/events/$eventId/staff/assign');
                      },
                      icon: const Icon(Icons.person_add_alt_1),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (staffList.isEmpty)
                  const Text('Este evento todavía no tiene staff asignado.')
                else
                  ...staffList.map((EventStaffModel assignment) {
                    return _StaffAssignmentTile(
                      eventId: eventId,
                      assignment: assignment,
                    );
                  }),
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
            return Text('No se pudo cargar el staff: $error');
          },
        ),
      ),
    );
  }
}

class _StaffAssignmentTile extends ConsumerWidget {
  const _StaffAssignmentTile({required this.eventId, required this.assignment});

  final String eventId;
  final EventStaffModel assignment;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    try {
      await ref
          .read(eventStaffRepositoryProvider)
          .removeStaffFromEvent(
            eventId: eventId,
            usuarioId: assignment.usuarioId,
          );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Staff removido del evento.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo remover el staff: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.person_outline)),
      title: Text(assignment.nombreSnapshot),
      subtitle: Text(
        '${AppFormatters.labelFromKey(assignment.funcion)} - Ingreso: ${assignment.horaIngreso}\n'
        'Estado: ${AppFormatters.labelFromKey(assignment.estado)}',
      ),
      trailing: IconButton(
        tooltip: 'Remover',
        onPressed: () {
          _remove(context, ref);
        },
        icon: const Icon(Icons.delete_outline),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.items});

  final String title;
  final List<_InfoItem> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ...items.map((_InfoItem item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _InfoRow(item: item),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.item});

  final _InfoItem item;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(item.label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(item.value.isEmpty ? '-' : item.value),
      ],
    );
  }
}

class _InfoItem {
  const _InfoItem(this.label, this.value);

  final String label;
  final String value;
}
