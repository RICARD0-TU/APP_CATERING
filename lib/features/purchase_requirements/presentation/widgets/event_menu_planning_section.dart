import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/purchase_requirements/data/models/event_purchase_requirement_model.dart';
import 'package:catering_app/features/purchase_requirements/presentation/providers/event_purchase_requirements_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventMenuPlanningSection extends ConsumerWidget {
  const EventMenuPlanningSection({required this.eventId, super.key});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requirementsState = ref.watch(
      eventPurchaseRequirementsProvider(eventId),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: requirementsState.when(
          data: (List<EventPurchaseRequirementModel> requirements) {
            final num total = requirements.fold<num>(0, (
              num sum,
              EventPurchaseRequirementModel item,
            ) {
              return sum + item.costoEstimado;
            });

            final bool hasRequirements = requirements.isNotEmpty;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const CircleAvatar(
                      backgroundColor: Color(0xFFFFE3D5),
                      foregroundColor: Color(0xFFE86A33),
                      child: Icon(Icons.menu_book_outlined),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Menú y compras',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      AppFormatters.currency(total),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  hasRequirements
                      ? 'Lista generada con ${requirements.length} insumo(s).'
                      : 'Genera la lista de compras desde el menú y las recetas del evento.',
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () {
                    context.push('/events/$eventId/menu-requirements');
                  },
                  icon: const Icon(Icons.playlist_add_check),
                  label: Text(
                    hasRequirements
                        ? 'Ver lista de compras'
                        : 'Generar compras',
                  ),
                ),
                if (hasRequirements) ...<Widget>[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      context.push('/events/$eventId/purchases');
                    },
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: const Text('Compras reales'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      context.push('/events/$eventId/consumption');
                    },
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Consumo y mermas'),
                  ),
                ],
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object error, StackTrace stackTrace) {
            return Text('No se pudo cargar compras: $error');
          },
        ),
      ),
    );
  }
}
