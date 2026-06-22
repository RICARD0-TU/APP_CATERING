import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/utils/route_estimator.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/checklists/presentation/widgets/checklist_items_section.dart';
import 'package:catering_app/features/incidents/presentation/widgets/incident_items_section.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:catering_app/features/staff/data/models/event_staff_model.dart';
import 'package:catering_app/features/staff/presentation/providers/staff_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class StaffAssignmentsPage extends ConsumerWidget {
  const StaffAssignmentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<User?> authState = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(title: const BrandedAppBarTitle('Mis eventos asignados')),
      body: SafeArea(
        child: authState.when(
          data: (User? user) {
            if (user == null) {
              return const Center(child: Text('No hay una sesión activa.'));
            }

            final assignmentsState = ref.watch(
              staffAssignmentsByUserProvider(user.uid),
            );

            return assignmentsState.when(
              data: (List<EventStaffModel> assignments) {
                if (assignments.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Todavía no tienes eventos asignados.',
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
                      return _AssignmentsSummaryCard(count: assignments.length);
                    }

                    return _StaffAssignmentCard(
                      assignment: assignments[index - 1],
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
                      'No se pudieron cargar tus eventos.\n$error',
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

class _StaffAssignmentCard extends ConsumerStatefulWidget {
  const _StaffAssignmentCard({required this.assignment});

  final EventStaffModel assignment;

  @override
  ConsumerState<_StaffAssignmentCard> createState() =>
      _StaffAssignmentCardState();
}

class _AssignmentsSummaryCard extends StatelessWidget {
  const _AssignmentsSummaryCard({required this.count});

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
                    '$count evento${count == 1 ? '' : 's'} asignado${count == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Abre cada tarjeta para ver ruta, asistencia, tareas e incidencias.',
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

class _StaffAssignmentCardState extends ConsumerState<_StaffAssignmentCard> {
  bool _isRegisteringCheckIn = false;
  bool _isRegisteringCheckOut = false;
  bool _isOpeningMap = false;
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

    if (permission == LocationPermission.denied) {
      _showMessage('Permiso de ubicación denegado.');
      return null;
    }

    if (permission == LocationPermission.deniedForever) {
      _showMessage(
        'Permiso de ubicación denegado permanentemente. Actívalo desde ajustes.',
      );
      return null;
    }

    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
    );

    return Geolocator.getCurrentPosition(locationSettings: locationSettings);
  }

  Future<void> _registerCheckIn() async {
    setState(() {
      _isRegisteringCheckIn = true;
    });

    try {
      final Position? position = await _getCurrentPosition();

      if (position == null) {
        return;
      }

      await ref
          .read(eventStaffRepositoryProvider)
          .registerCheckIn(
            eventId: widget.assignment.eventId,
            usuarioId: widget.assignment.usuarioId,
            latitud: position.latitude,
            longitud: position.longitude,
          );

      _showMessage('Check-in registrado correctamente.');
    } catch (error) {
      _showMessage('No se pudo registrar el check-in: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isRegisteringCheckIn = false;
        });
      }
    }
  }

  Future<void> _registerCheckOut() async {
    setState(() {
      _isRegisteringCheckOut = true;
    });

    try {
      final Position? position = await _getCurrentPosition();

      if (position == null) {
        return;
      }

      await ref
          .read(eventStaffRepositoryProvider)
          .registerCheckOut(
            eventId: widget.assignment.eventId,
            usuarioId: widget.assignment.usuarioId,
            latitud: position.latitude,
            longitud: position.longitude,
          );

      _showMessage('Check-out registrado correctamente.');
    } catch (error) {
      _showMessage('No se pudo registrar el check-out: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isRegisteringCheckOut = false;
        });
      }
    }
  }

  Future<void> _openGoogleMaps(EventModel event) async {
    setState(() {
      _isOpeningMap = true;
      _routeMessage = null;
    });

    try {
      final String query = event.direccion.trim().isEmpty
          ? event.clienteNombre
          : event.direccion.trim();

      if (event.latitud != null && event.longitud != null) {
        final Position? position = await _getCurrentPosition();

        if (position != null) {
          final RouteEstimate estimate = RouteEstimator.estimate(
            originLatitude: position.latitude,
            originLongitude: position.longitude,
            destinationLatitude: event.latitud!,
            destinationLongitude: event.longitud!,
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
        destinationLatitude: event.latitud,
        destinationLongitude: event.longitud,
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

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return '-';
    }

    return DateFormat('dd/MM/yyyy hh:mm a').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final EventStaffModel assignment = widget.assignment;
    final eventState = ref.watch(eventByIdStreamProvider(assignment.eventId));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: eventState.when(
          data: (EventModel? event) {
            final String fecha = event?.fechaEvento == null
                ? 'Sin fecha'
                : DateFormat('dd/MM/yyyy').format(event!.fechaEvento!);
            final String titulo =
                event?.clienteNombre ?? 'Evento no encontrado';
            final String resumen = [
              fecha,
              event?.tipoEvento ?? '-',
              AppFormatters.labelFromKey(assignment.funcion),
            ].join(' · ');

            return ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.12),
                child: Icon(
                  Icons.event_available_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              title: Text(
                titulo,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              subtitle: Text(resumen),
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
                Text('Tipo: ${event?.tipoEvento ?? '-'}'),
                Text('Dirección: ${event?.direccion ?? '-'}'),
                const Divider(height: 24),
                const Text(
                  'Hoja de ruta',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Función: ${AppFormatters.labelFromKey(assignment.funcion)}',
                ),
                Text('Hora de ingreso: ${assignment.horaIngreso}'),
                Text(
                  'Salida estimada: ${assignment.horaSalidaEstimada.isEmpty ? '-' : assignment.horaSalidaEstimada}',
                ),
                Text(
                  'Vestimenta: ${assignment.vestimenta.isEmpty ? '-' : assignment.vestimenta}',
                ),
                Text(
                  'Estado: ${AppFormatters.labelFromKey(assignment.estado)}',
                ),
                if (assignment.observaciones.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Text('Observaciones: ${assignment.observaciones}'),
                ],
                const SizedBox(height: 16),
                if (event != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      OutlinedButton.icon(
                        onPressed: _isOpeningMap
                            ? null
                            : () {
                                _openGoogleMaps(event);
                              },
                        icon: _isOpeningMap
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.map_outlined),
                        label: Text(
                          _isOpeningMap
                              ? 'Calculando ruta...'
                              : 'Calcular y abrir ruta',
                        ),
                      ),
                      if (_routeMessage != null) ...<Widget>[
                        const SizedBox(height: 8),
                        _RouteEstimateBox(
                          message: _routeMessage!,
                          estimate: _routeEstimate,
                        ),
                      ],
                    ],
                  ),
                const SizedBox(height: 16),
                _CheckInStatusBox(
                  assignment: assignment,
                  formattedCheckIn: _formatDate(assignment.checkInHoraServidor),
                  formattedCheckOut: _formatDate(
                    assignment.checkOutHoraServidor,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed:
                            assignment.checkInRealizado ||
                                _isRegisteringCheckIn ||
                                _isRegisteringCheckOut
                            ? null
                            : _registerCheckIn,
                        icon: _isRegisteringCheckIn
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.login_outlined),
                        label: Text(
                          _isRegisteringCheckIn ? 'Registrando...' : 'Check-in',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            !assignment.checkInRealizado ||
                                assignment.checkOutRealizado ||
                                _isRegisteringCheckIn ||
                                _isRegisteringCheckOut
                            ? null
                            : _registerCheckOut,
                        icon: _isRegisteringCheckOut
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.logout_outlined),
                        label: Text(
                          _isRegisteringCheckOut
                              ? 'Registrando...'
                              : 'Check-out',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                IncidentItemsSection(
                  eventId: assignment.eventId,
                  title: 'Incidencias del evento',
                  showCreateButton: true,
                  allowStatusChange: false,
                  onCreatePressed: () {
                    final String returnTo = Uri.encodeComponent(
                      AppRoutes.staffAssignments,
                    );
                    context.push(
                      '/events/${assignment.eventId}/incidents/create?rolReporta=${AppRoles.staff}&returnTo=$returnTo',
                    );
                  },
                ),
                const SizedBox(height: 16),
                ChecklistItemsSection(
                  eventId: assignment.eventId,
                  title: 'Mis tareas del evento',
                  roleFilter: AppRoles.staff,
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

class _CheckInStatusBox extends StatelessWidget {
  const _CheckInStatusBox({
    required this.assignment,
    required this.formattedCheckIn,
    required this.formattedCheckOut,
  });

  final EventStaffModel assignment;
  final String formattedCheckIn;
  final String formattedCheckOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD8DEE9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Asistencia',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            assignment.checkInRealizado
                ? 'Check-in realizado: $formattedCheckIn'
                : 'Check-in pendiente',
          ),
          if (assignment.checkInLatitud != null &&
              assignment.checkInLongitud != null)
            Text(
              'Ubicación check-in: ${assignment.checkInLatitud}, ${assignment.checkInLongitud}',
            ),
          const SizedBox(height: 6),
          Text(
            assignment.checkOutRealizado
                ? 'Check-out realizado: $formattedCheckOut'
                : 'Check-out pendiente',
          ),
          if (assignment.checkOutLatitud != null &&
              assignment.checkOutLongitud != null)
            Text(
              'Ubicación check-out: ${assignment.checkOutLatitud}, ${assignment.checkOutLongitud}',
            ),
        ],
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
