import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/inventory/data/models/event_inventory_item_model.dart';
import 'package:catering_app/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventInventorySection extends ConsumerWidget {
  const EventInventorySection({required this.event, super.key});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inventoryState = ref.watch(eventInventoryByEventProvider(event.id));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: inventoryState.when(
          data: (List<EventInventoryItemModel> items) {
            final int totalItems = items.length;
            final int faltantes = items
                .where(
                  (EventInventoryItemModel item) =>
                      item.estado == AppInventoryStatus.faltante ||
                      item.estado == AppInventoryStatus.perdido,
                )
                .length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Inventario operativo',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Agregar ítem',
                      onPressed: () {
                        context.push('/events/${event.id}/inventory/create');
                      },
                      icon: const Icon(Icons.add_box_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Ítems: $totalItems · Faltantes/Pérdidas: $faltantes'),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  const Text(
                    'Este evento todavía no tiene inventario registrado.',
                  )
                else
                  ...items.map((EventInventoryItemModel item) {
                    return _InventoryItemTile(item: item);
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
            return Text('No se pudo cargar inventario: $error');
          },
        ),
      ),
    );
  }
}

class _InventoryItemTile extends ConsumerWidget {
  const _InventoryItemTile({required this.item});

  final EventInventoryItemModel item;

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
          .read(eventInventoryRepositoryProvider)
          .updateInventoryStatus(
            eventId: item.eventId,
            itemId: item.id,
            status: status,
            updatedBy: currentUser.uid,
          );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Estado de inventario actualizado.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo actualizar inventario: $error')),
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
          title: const Text('Eliminar ítem'),
          content: Text(
            'Se eliminará "${item.nombre}" del inventario. ¿Deseas continuar?',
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
          .read(eventInventoryRepositoryProvider)
          .deleteInventoryItem(eventId: item.eventId, itemId: item.id);

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Ítem eliminado.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar el ítem: $error')),
        );
      }
    }
  }

  String _formatNumber(num value) {
    if (value % 1 == 0) {
      return value.toInt().toString();
    }

    return value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final num diferencia = item.cantidadCargada - item.cantidadRetornada;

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
                  item.nombre,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Editar ítem',
                onPressed: () {
                  context.push(
                    '/events/${item.eventId}/inventory/${item.id}/edit',
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Eliminar ítem',
                onPressed: () {
                  _delete(context: context, ref: ref);
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Categoría: ${AppFormatters.labelFromKey(item.categoria)}'),
          Text('Unidad: ${item.unidad.isEmpty ? '-' : item.unidad}'),
          Text(
            'Planificado: ${_formatNumber(item.cantidadPlanificada)} · '
            'Cargado: ${_formatNumber(item.cantidadCargada)} · '
            'Retornado: ${_formatNumber(item.cantidadRetornada)}',
          ),
          Text('Diferencia cargado-retornado: ${_formatNumber(diferencia)}'),
          if (item.costoUnitario > 0)
            Text(
              'Costo unitario referencial: ${AppFormatters.currency(item.costoUnitario)}',
            ),
          if (item.observaciones.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text('Observaciones: ${item.observaciones}'),
          ],
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey<String>('${item.id}-${item.estado}'),
            initialValue: AppInventoryStatus.values.contains(item.estado)
                ? item.estado
                : AppInventoryStatus.pendiente,
            decoration: const InputDecoration(
              labelText: 'Estado del ítem',
              prefixIcon: Icon(Icons.inventory_2_outlined),
            ),
            items: AppInventoryStatus.values.map((String status) {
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
