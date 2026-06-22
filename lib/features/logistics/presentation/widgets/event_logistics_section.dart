import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/utils/route_estimator.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/logistics/data/models/event_logistics_model.dart';
import 'package:catering_app/features/logistics/presentation/providers/logistics_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class EventLogisticsSection extends ConsumerStatefulWidget {
  const EventLogisticsSection({required this.event, super.key});

  final EventModel event;

  @override
  ConsumerState<EventLogisticsSection> createState() =>
      _EventLogisticsSectionState();
}

class _EventLogisticsSectionState extends ConsumerState<EventLogisticsSection> {
  bool _isOpeningMap = false;
  bool _isDeleting = false;
  RouteEstimate? _routeEstimate;
  String? _routeMessage;

  Future<Position?> _getCurrentPosition() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      _showMessage('Activa la ubicación del dispositivo.');
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _showMessage('No se pudo obtener permiso de ubicación.');
      return null;
    }

    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
    );

    return Geolocator.getCurrentPosition(locationSettings: locationSettings);
  }

  Future<void> _openGoogleMaps() async {
    setState(() {
      _isOpeningMap = true;
      _routeMessage = null;
    });

    try {
      final String query = widget.event.direccion.trim().isEmpty
          ? widget.event.clienteNombre
          : widget.event.direccion.trim();

      if (widget.event.latitud != null && widget.event.longitud != null) {
        final Position? position = await _getCurrentPosition();

        if (position != null) {
          final RouteEstimate estimate = RouteEstimator.estimate(
            originLatitude: position.latitude,
            originLongitude: position.longitude,
            destinationLatitude: widget.event.latitud!,
            destinationLongitude: widget.event.longitud!,
          );

          setState(() {
            _routeEstimate = estimate;
            _routeMessage =
                'Distancia estimada ${estimate.distanceText} · ${estimate.durationText} aprox.';
          });
        }
      } else {
        setState(() {
          _routeEstimate = null;
          _routeMessage =
              'Ruta abierta por dirección. Agrega coordenadas al evento para estimar distancia y duración.';
        });
      }

      final Uri uri = RouteEstimator.googleMapsDirectionsUri(
        destinationLabel: query,
        destinationLatitude: widget.event.latitud,
        destinationLongitude: widget.event.longitud,
      );

      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        _showMessage('No se pudo abrir Google Maps.');
      }
    } catch (error) {
      _showMessage('No se pudo abrir la ruta: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningMap = false;
        });
      }
    }
  }

  Future<void> _updateStatus(
    EventLogisticsModel logistics,
    String status,
  ) async {
    final currentUser = ref.read(authRepositoryProvider).currentUser;

    if (currentUser == null) {
      _showMessage('No se encontró una sesión activa.');
      return;
    }

    try {
      await ref
          .read(eventLogisticsRepositoryProvider)
          .updateLogisticsStatus(
            eventId: logistics.eventId,
            status: status,
            updatedBy: currentUser.uid,
          );

      _showMessage('Estado logístico actualizado.');
    } catch (error) {
      _showMessage('No se pudo actualizar logística: $error');
    }
  }

  Future<void> _deleteLogistics() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Eliminar logística'),
          content: const Text(
            'Se eliminará la información logística de este evento. ¿Deseas continuar?',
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
      await ref
          .read(eventLogisticsRepositoryProvider)
          .deleteLogistics(eventId: widget.event.id);

      _showMessage('Logística eliminada.');
    } catch (error) {
      _showMessage('No se pudo eliminar logística: $error');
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
    final logisticsState = ref.watch(
      eventLogisticsByEventProvider(widget.event.id),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: logisticsState.when(
          data: (EventLogisticsModel? logistics) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Logística / Ruta de despacho',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: logistics == null
                          ? 'Registrar logística'
                          : 'Editar logística',
                      onPressed: () {
                        context.push(
                          '/events/${widget.event.id}/logistics/edit',
                        );
                      },
                      icon: Icon(
                        logistics == null
                            ? Icons.local_shipping_outlined
                            : Icons.edit_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (logistics == null)
                  const Text(
                    'Este evento todavía no tiene información logística registrada.',
                  )
                else ...<Widget>[
                  _InfoLine(label: 'Vehículo', value: logistics.vehiculo),
                  _InfoLine(label: 'Placa', value: logistics.placa),
                  _InfoLine(
                    label: 'Conductor',
                    value: logistics.conductorNombre,
                  ),
                  _InfoLine(
                    label: 'Teléfono conductor',
                    value: logistics.conductorTelefono,
                  ),
                  _InfoLine(
                    label: 'Hora de salida',
                    value: logistics.horaSalida,
                  ),
                  _InfoLine(
                    label: 'Llegada estimada',
                    value: logistics.horaEstimadaLlegada,
                  ),
                  if (logistics.observaciones.isNotEmpty)
                    _InfoLine(
                      label: 'Observaciones',
                      value: logistics.observaciones,
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey<String>(logistics.estado),
                    initialValue:
                        AppLogisticsStatus.values.contains(logistics.estado)
                        ? logistics.estado
                        : AppLogisticsStatus.pendiente,
                    decoration: const InputDecoration(
                      labelText: 'Estado logístico',
                      prefixIcon: Icon(Icons.flag_outlined),
                    ),
                    items: AppLogisticsStatus.values.map((String status) {
                      return DropdownMenuItem<String>(
                        value: status,
                        child: Text(AppFormatters.labelFromKey(status)),
                      );
                    }).toList(),
                    onChanged: (String? value) {
                      if (value == null) {
                        return;
                      }

                      _updateStatus(logistics, value);
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _isOpeningMap ? null : _openGoogleMaps,
                    icon: _isOpeningMap
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.map_outlined),
                    label: Text(
                      _isOpeningMap
                          ? 'Abriendo ruta...'
                          : 'Abrir ruta en Google Maps',
                    ),
                  ),
                  if (_routeMessage != null) ...<Widget>[
                    const SizedBox(height: 8),
                    _RouteEstimateBox(
                      message: _routeMessage!,
                      estimate: _routeEstimate,
                    ),
                  ],
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _isDeleting ? null : _deleteLogistics,
                    icon: _isDeleting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline),
                    label: Text(
                      _isDeleting ? 'Eliminando...' : 'Eliminar logística',
                    ),
                  ),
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
            return Text('No se pudo cargar logística: $error');
          },
        ),
      ),
    );
  }
}

class _RouteEstimateBox extends StatelessWidget {
  const _RouteEstimateBox({required this.message, required this.estimate});

  final String message;
  final RouteEstimate? estimate;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            estimate == null ? Icons.info_outline : Icons.route_outlined,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text('$label: ${value.isEmpty ? '-' : value}'),
    );
  }
}
