import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/checklists/data/models/checklist_item_model.dart';
import 'package:catering_app/features/checklists/presentation/providers/checklist_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChecklistItemsSection extends ConsumerWidget {
  const ChecklistItemsSection({
    required this.eventId,
    required this.title,
    this.roleFilter,
    this.showCreateButton = false,
    this.onCreatePressed,
    super.key,
  });

  final String eventId;
  final String title;
  final String? roleFilter;
  final bool showCreateButton;
  final VoidCallback? onCreatePressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checklistState = ref.watch(
      filteredChecklistByEventProvider(
        ChecklistQuery(eventId: eventId, roleFilter: roleFilter),
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: checklistState.when(
          data: (List<ChecklistItemModel> items) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (showCreateButton)
                      IconButton.filledTonal(
                        tooltip: 'Crear tarea',
                        onPressed: onCreatePressed,
                        icon: const Icon(Icons.add_task),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  const Text('No hay tareas registradas para esta sección.')
                else
                  ...items.map((ChecklistItemModel item) {
                    return _ChecklistItemTile(
                      item: item,
                      allowDelete: roleFilter == null,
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
            return Text('No se pudo cargar el checklist: $error');
          },
        ),
      ),
    );
  }
}

class _ChecklistItemTile extends ConsumerWidget {
  const _ChecklistItemTile({required this.item, required this.allowDelete});

  final ChecklistItemModel item;
  final bool allowDelete;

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
          .read(checklistRepositoryProvider)
          .updateChecklistStatus(
            eventId: item.eventId,
            itemId: item.id,
            status: status,
            updatedBy: currentUser.uid,
          );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Estado de tarea actualizado.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo actualizar la tarea: $error')),
        );
      }
    }
  }

  Future<void> _delete({
    required BuildContext context,
    required WidgetRef ref,
  }) async {
    try {
      await ref
          .read(checklistRepositoryProvider)
          .deleteChecklistItem(eventId: item.eventId, itemId: item.id);

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Tarea eliminada.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar la tarea: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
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
                  item.titulo,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (allowDelete)
                IconButton(
                  tooltip: 'Eliminar tarea',
                  onPressed: () {
                    _delete(context: context, ref: ref);
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          if (item.descripcion.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(item.descripcion),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _ChipText('Rol: ${AppFormatters.labelFromKey(item.rolAsignado)}'),
              _ChipText('Etapa: ${AppFormatters.labelFromKey(item.etapa)}'),
              _ChipText(
                'Prioridad: ${AppFormatters.labelFromKey(item.prioridad)}',
              ),
              if (item.obligatoria) const _ChipText('Obligatoria'),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey<String>('${item.id}-${item.estado}'),
            initialValue: item.estado,
            decoration: const InputDecoration(
              labelText: 'Estado',
              prefixIcon: Icon(Icons.task_alt),
            ),
            items: AppChecklistStatus.values.map((String status) {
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

class _ChipText extends StatelessWidget {
  const _ChipText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text(text), visualDensity: VisualDensity.compact);
  }
}
