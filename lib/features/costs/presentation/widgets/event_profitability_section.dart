import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/costs/data/models/event_cost_model.dart';
import 'package:catering_app/features/costs/presentation/providers/costs_providers.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/inventory/data/models/event_inventory_item_model.dart';
import 'package:catering_app/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:catering_app/features/payments/data/models/event_payment_model.dart';
import 'package:catering_app/features/payments/presentation/providers/payments_providers.dart';
import 'package:catering_app/features/staff/data/models/event_staff_model.dart';
import 'package:catering_app/features/staff/presentation/providers/staff_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventProfitabilitySection extends ConsumerWidget {
  const EventProfitabilitySection({required this.event, super.key});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsState = ref.watch(eventPaymentsByEventProvider(event.id));
    final costsState = ref.watch(eventCostsByEventProvider(event.id));
    final inventoryState = ref.watch(eventInventoryByEventProvider(event.id));
    final staffState = ref.watch(eventStaffStreamProvider(event.id));

    final bool loading =
        paymentsState.isLoading ||
        costsState.isLoading ||
        inventoryState.isLoading ||
        staffState.isLoading;

    final Object? error =
        paymentsState.error ??
        costsState.error ??
        inventoryState.error ??
        staffState.error;

    if (loading) {
      return const Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (error != null) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text('No se pudo calcular rentabilidad: $error'),
        ),
      );
    }

    final List<EventPaymentModel> payments =
        paymentsState.value ?? <EventPaymentModel>[];
    final List<EventCostModel> costs = costsState.value ?? <EventCostModel>[];
    final List<EventInventoryItemModel> inventory =
        inventoryState.value ?? <EventInventoryItemModel>[];
    final List<EventStaffModel> staffAssignments =
        staffState.value ?? <EventStaffModel>[];

    final _ProfitabilitySummary summary = _calculateSummary(
      payments: payments,
      costs: costs,
      inventory: inventory,
      staffAssignments: staffAssignments,
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Costos y rentabilidad',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Registrar costo',
                  onPressed: () {
                    context.push('/events/${event.id}/costs/create');
                  },
                  icon: const Icon(Icons.add_card_outlined),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _SummaryChip(
                  label: 'Ingresos netos',
                  value: _currency(summary.ingresoNeto),
                ),
                _SummaryChip(
                  label: 'Costos totales',
                  value: _currency(summary.costoTotal),
                ),
                _SummaryChip(
                  label: 'Utilidad',
                  value: _currency(summary.utilidad),
                ),
                _SummaryChip(
                  label: 'Margen',
                  value: '${summary.margen.toStringAsFixed(2)}%',
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SummaryRow(
              label: 'Pagos registrados',
              value: _currency(summary.totalIngresos),
            ),
            _SummaryRow(
              label: 'Devoluciones',
              value: _currency(summary.totalDevoluciones),
            ),
            _SummaryRow(
              label: 'Costos operativos registrados',
              value: _currency(summary.costosRegistrados),
            ),
            _SummaryRow(
              label: 'Costo staff asignado',
              value: _currency(summary.costoStaff),
            ),
            _SummaryRow(
              label: 'Pérdidas estimadas de inventario',
              value: _currency(summary.perdidasInventario),
            ),
            const SizedBox(height: 12),
            const Text(
              'Detalle de costos registrados',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (costs.isEmpty)
              const Text('Todavía no hay costos registrados manualmente.')
            else
              ...costs.map((EventCostModel cost) {
                return _CostTile(cost: cost);
              }),
          ],
        ),
      ),
    );
  }

  _ProfitabilitySummary _calculateSummary({
    required List<EventPaymentModel> payments,
    required List<EventCostModel> costs,
    required List<EventInventoryItemModel> inventory,
    required List<EventStaffModel> staffAssignments,
  }) {
    num totalIngresos = 0;
    num totalDevoluciones = 0;

    for (final EventPaymentModel payment in payments) {
      if (payment.estado == AppPaymentStatus.anulado) {
        continue;
      }

      if (payment.tipo == 'devolucion') {
        totalDevoluciones += payment.monto;
      } else {
        totalIngresos += payment.monto;
      }
    }

    num costosRegistrados = 0;

    for (final EventCostModel cost in costs) {
      if (cost.estado == AppCostStatus.anulado) {
        continue;
      }

      costosRegistrados += cost.monto;
    }

    num costoStaff = 0;

    for (final EventStaffModel assignment in staffAssignments) {
      costoStaff += assignment.pagoAcordado;
    }

    num perdidasInventario = 0;

    for (final EventInventoryItemModel item in inventory) {
      final bool observed =
          item.estado == AppInventoryStatus.perdido ||
          item.estado == AppInventoryStatus.faltante ||
          item.estado == AppInventoryStatus.parcial;

      if (!observed || item.costoUnitario <= 0) {
        continue;
      }

      final num diferenciaRetorno =
          item.cantidadCargada - item.cantidadRetornada;
      final num diferenciaCarga =
          item.cantidadPlanificada - item.cantidadCargada;

      final num cantidadObservada = <num>[diferenciaRetorno, diferenciaCarga, 0]
          .reduce((num current, num next) {
            return current > next ? current : next;
          });

      perdidasInventario += cantidadObservada * item.costoUnitario;
    }

    final num ingresoNeto = totalIngresos - totalDevoluciones;
    final num costoTotal = costosRegistrados + costoStaff + perdidasInventario;
    final num utilidad = ingresoNeto - costoTotal;
    final num margen = ingresoNeto == 0 ? 0 : (utilidad / ingresoNeto) * 100;

    return _ProfitabilitySummary(
      totalIngresos: totalIngresos,
      totalDevoluciones: totalDevoluciones,
      ingresoNeto: ingresoNeto,
      costosRegistrados: costosRegistrados,
      costoStaff: costoStaff,
      perdidasInventario: perdidasInventario,
      costoTotal: costoTotal,
      utilidad: utilidad,
      margen: margen,
    );
  }

  static String _currency(num value) {
    return AppFormatters.currency(value);
  }
}

class _CostTile extends ConsumerWidget {
  const _CostTile({required this.cost});

  final EventCostModel cost;

  Future<void> _updateStatus({
    required BuildContext context,
    required WidgetRef ref,
    required String status,
  }) async {
    final currentUser = ref.read(authRepositoryProvider).currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se encontró una sesión activa.')),
      );
      return;
    }

    try {
      await ref
          .read(eventCostsRepositoryProvider)
          .updateCostStatus(
            eventId: cost.eventId,
            costId: cost.id,
            status: status,
            updatedBy: currentUser.uid,
          );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Estado de costo actualizado.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo actualizar el costo: $error')),
        );
      }
    }
  }

  Future<void> _delete({
    required BuildContext context,
    required WidgetRef ref,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Eliminar costo'),
          content: Text(
            'Se eliminará "${cost.descripcion}". ¿Deseas continuar?',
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

    try {
      await ref
          .read(eventCostsRepositoryProvider)
          .deleteCost(eventId: cost.eventId, costId: cost.id);

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Costo eliminado.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar el costo: $error')),
        );
      }
    }
  }

  String _currency(num value) {
    return AppFormatters.currency(value);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  cost.descripcion.isEmpty
                      ? 'Costo sin descripción'
                      : cost.descripcion,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Editar costo',
                onPressed: () {
                  context.push('/events/${cost.eventId}/costs/${cost.id}/edit');
                },
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Eliminar costo',
                onPressed: () {
                  _delete(context: context, ref: ref);
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Tipo: ${AppFormatters.labelFromKey(cost.tipo)}'),
          if (cost.proveedorNombreSnapshot.isNotEmpty)
            Text('Proveedor: ${cost.proveedorNombreSnapshot}'),
          Text('Monto: ${_currency(cost.monto)}'),
          if (cost.observaciones.isNotEmpty)
            Text('Observaciones: ${cost.observaciones}'),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey<String>('${cost.id}-${cost.estado}'),
            initialValue: AppCostStatus.values.contains(cost.estado)
                ? cost.estado
                : AppCostStatus.registrado,
            decoration: const InputDecoration(
              labelText: 'Estado del costo',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            items: AppCostStatus.values.map((String status) {
              return DropdownMenuItem<String>(
                value: status,
                child: Text(AppFormatters.labelFromKey(status)),
              );
            }).toList(),
            onChanged: (String? value) {
              if (value == null) {
                return;
              }

              _updateStatus(context: context, ref: ref, status: value);
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label: $value'),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _ProfitabilitySummary {
  const _ProfitabilitySummary({
    required this.totalIngresos,
    required this.totalDevoluciones,
    required this.ingresoNeto,
    required this.costosRegistrados,
    required this.costoStaff,
    required this.perdidasInventario,
    required this.costoTotal,
    required this.utilidad,
    required this.margen,
  });

  final num totalIngresos;
  final num totalDevoluciones;
  final num ingresoNeto;
  final num costosRegistrados;
  final num costoStaff;
  final num perdidasInventario;
  final num costoTotal;
  final num utilidad;
  final num margen;
}
