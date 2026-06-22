import 'dart:io';

import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/incidents/data/models/incident_model.dart';
import 'package:catering_app/features/incidents/presentation/providers/incidents_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class IncidentItemsSection extends ConsumerWidget {
  const IncidentItemsSection({
    required this.eventId,
    required this.title,
    this.showCreateButton = false,
    this.allowStatusChange = true,
    this.onCreatePressed,
    super.key,
  });

  final String eventId;
  final String title;
  final bool showCreateButton;
  final bool allowStatusChange;
  final VoidCallback? onCreatePressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incidentsState = ref.watch(incidentsByEventProvider(eventId));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: incidentsState.when(
          data: (List<IncidentModel> incidents) {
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
                        tooltip: 'Reportar incidencia',
                        onPressed: onCreatePressed,
                        icon: const Icon(Icons.report_problem_outlined),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (incidents.isEmpty)
                  const Text('No hay incidencias registradas.')
                else
                  ...incidents.map((IncidentModel incident) {
                    return _IncidentTile(
                      incident: incident,
                      allowStatusChange: allowStatusChange,
                      allowDelete: allowStatusChange,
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
            return Text('No se pudieron cargar las incidencias: $error');
          },
        ),
      ),
    );
  }
}

class _IncidentTile extends ConsumerWidget {
  const _IncidentTile({
    required this.incident,
    required this.allowStatusChange,
    required this.allowDelete,
  });

  final IncidentModel incident;
  final bool allowStatusChange;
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
          .read(incidentsRepositoryProvider)
          .updateIncidentStatus(
            eventId: incident.eventId,
            incidentId: incident.id,
            status: status,
            updatedBy: currentUser.uid,
          );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Estado de incidencia actualizado.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo actualizar la incidencia: $error'),
          ),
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
          .read(incidentsRepositoryProvider)
          .deleteIncident(eventId: incident.eventId, incidentId: incident.id);

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Incidencia eliminada.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar la incidencia: $error')),
        );
      }
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return '-';
    }

    return DateFormat('dd/MM/yyyy hh:mm a').format(date);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? localPath = incident.fotoLocalPath;
    final bool hasLocalImage =
        localPath != null &&
        localPath.trim().isNotEmpty &&
        File(localPath).existsSync();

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
                  '${AppFormatters.labelFromKey(incident.tipo)} - ${AppFormatters.labelFromKey(incident.prioridad)}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (allowDelete)
                IconButton(
                  tooltip: 'Eliminar incidencia',
                  onPressed: () {
                    _delete(context: context, ref: ref);
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(incident.descripcion),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _ChipText(
                'Estado: ${AppFormatters.labelFromKey(incident.estado)}',
              ),
              _ChipText(
                'Rol: ${AppFormatters.labelFromKey(incident.rolReporta)}',
              ),
              _ChipText('Reportado por: ${incident.reportadoPorNombre}'),
              _ChipText('Fecha: ${_formatDate(incident.fechaReporte)}'),
              if (incident.pendienteSubida)
                const _ChipText('Foto pendiente de subida'),
            ],
          ),
          if (incident.latitud != null &&
              incident.longitud != null) ...<Widget>[
            const SizedBox(height: 8),
            Text('Ubicación: ${incident.latitud}, ${incident.longitud}'),
          ],
          if (hasLocalImage) ...<Widget>[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(
                File(localPath),
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ] else if (localPath != null &&
              localPath.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Foto local no disponible en este dispositivo: $localPath',
              style: const TextStyle(fontSize: 12),
            ),
          ],
          if (allowStatusChange) ...<Widget>[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('${incident.id}-${incident.estado}'),
              initialValue: incident.estado,
              decoration: const InputDecoration(
                labelText: 'Estado de incidencia',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: AppIncidentStatus.values.map((String status) {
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
