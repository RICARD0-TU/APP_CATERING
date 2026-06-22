import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/app_time_field.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:catering_app/features/logistics/data/models/event_logistics_model.dart';
import 'package:catering_app/features/logistics/presentation/providers/logistics_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventLogisticsFormPage extends ConsumerStatefulWidget {
  const EventLogisticsFormPage({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<EventLogisticsFormPage> createState() =>
      _EventLogisticsFormPageState();
}

class _EventLogisticsFormPageState
    extends ConsumerState<EventLogisticsFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _vehiculoController = TextEditingController();
  final TextEditingController _placaController = TextEditingController();
  final TextEditingController _conductorNombreController =
      TextEditingController();
  final TextEditingController _conductorTelefonoController =
      TextEditingController();
  final TextEditingController _horaSalidaController = TextEditingController();
  final TextEditingController _horaLlegadaController = TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  String _estado = AppLogisticsStatus.pendiente;
  bool _isSaving = false;
  bool _initialDataLoaded = false;

  @override
  void dispose() {
    _vehiculoController.dispose();
    _placaController.dispose();
    _conductorNombreController.dispose();
    _conductorTelefonoController.dispose();
    _horaSalidaController.dispose();
    _horaLlegadaController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  void _loadInitialData(EventLogisticsModel? logistics) {
    if (_initialDataLoaded) {
      return;
    }

    if (logistics != null) {
      _vehiculoController.text = logistics.vehiculo;
      _placaController.text = logistics.placa;
      _conductorNombreController.text = logistics.conductorNombre;
      _conductorTelefonoController.text = logistics.conductorTelefono;
      _horaSalidaController.text = logistics.horaSalida;
      _horaLlegadaController.text = logistics.horaEstimadaLlegada;
      _observacionesController.text = logistics.observaciones;

      if (AppLogisticsStatus.values.contains(logistics.estado)) {
        _estado = logistics.estado;
      }
    }

    _initialDataLoaded = true;
  }

  Future<void> _save({
    required EventModel event,
    required EventLogisticsModel? currentLogistics,
  }) async {
    final FormState? form = _formKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    final User? currentUser = ref.read(authRepositoryProvider).currentUser;

    if (currentUser == null) {
      _showMessage('No se encontró una sesión activa.');
      return;
    }

    if (_hasInvalidSchedule()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final bool isNew = currentLogistics == null;

    final EventLogisticsModel logistics = EventLogisticsModel(
      eventId: widget.eventId,
      vehiculo: _vehiculoController.text.trim(),
      placa: _placaController.text.trim(),
      conductorNombre: _conductorNombreController.text.trim(),
      conductorTelefono: _conductorTelefonoController.text.trim(),
      horaSalida: _horaSalidaController.text.trim(),
      horaEstimadaLlegada: _horaLlegadaController.text.trim(),
      estado: _estado,
      observaciones: _observacionesController.text.trim(),
      creadoPor: currentLogistics?.creadoPor ?? currentUser.uid,
      actualizadoPor: currentUser.uid,
      fechaCreacion: currentLogistics?.fechaCreacion,
      fechaActualizacion: null,
    );

    try {
      await ref
          .read(eventLogisticsRepositoryProvider)
          .saveLogistics(logistics: logistics, isNew: isNew);

      if (!mounted) {
        return;
      }

      _showMessage(
        isNew
            ? 'Logística registrada correctamente.'
            : 'Logística actualizada correctamente.',
      );

      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/${event.id}');
      }
    } catch (error) {
      _showMessage('No se pudo guardar logística: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String? _requiredText(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }

    return null;
  }

  int? _parseTimeToMinutes(String value) {
    final RegExpMatch? match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM|a\.m\.|p\.m\.)?$',
      caseSensitive: false,
    ).firstMatch(value.trim());

    if (match == null) {
      return null;
    }

    int hour = int.tryParse(match.group(1) ?? '') ?? -1;
    final int minute = int.tryParse(match.group(2) ?? '') ?? -1;
    final String marker = (match.group(3) ?? '').toLowerCase();

    if ((marker == 'pm' || marker == 'p.m.') && hour < 12) {
      hour += 12;
    }

    if ((marker == 'am' || marker == 'a.m.') && hour == 12) {
      hour = 0;
    }

    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }

    return (hour * 60) + minute;
  }

  bool _hasInvalidSchedule() {
    final int? departure = _parseTimeToMinutes(_horaSalidaController.text);
    final int? arrival = _parseTimeToMinutes(_horaLlegadaController.text);

    if (departure == null || arrival == null) {
      _showMessage('Completa los horarios logísticos.');
      return true;
    }

    if (arrival < departure) {
      _showMessage('La llegada estimada no puede ser anterior a la salida.');
      return true;
    }

    return false;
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
    final AsyncValue<EventModel?> eventState = ref.watch(
      eventByIdStreamProvider(widget.eventId),
    );

    final AsyncValue<EventLogisticsModel?> logisticsState = ref.watch(
      eventLogisticsByEventProvider(widget.eventId),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Logística del evento')),
      body: SafeArea(
        child: eventState.when(
          data: (EventModel? event) {
            if (event == null) {
              return const Center(child: Text('El evento no existe.'));
            }

            return logisticsState.when(
              data: (EventLogisticsModel? currentLogistics) {
                _loadInitialData(currentLogistics);

                return Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: <Widget>[
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                event.clienteNombre,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text('Dirección: ${event.direccion}'),
                              Text('Servicio: ${event.horaServicio}'),
                              Text('Invitados: ${event.numeroInvitados}'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: <Widget>[
                              TextFormField(
                                controller: _vehiculoController,
                                validator: _requiredText,
                                enabled: !_isSaving,
                                decoration: const InputDecoration(
                                  labelText: 'Vehículo',
                                  hintText: 'Ejemplo: Furgón refrigerado',
                                  prefixIcon: Icon(
                                    Icons.local_shipping_outlined,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _placaController,
                                validator: _requiredText,
                                enabled: !_isSaving,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: const InputDecoration(
                                  labelText: 'Placa',
                                  hintText: 'Ejemplo: ABC-123',
                                  prefixIcon: Icon(
                                    Icons.confirmation_number_outlined,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _conductorNombreController,
                                validator: _requiredText,
                                enabled: !_isSaving,
                                decoration: const InputDecoration(
                                  labelText: 'Conductor',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _conductorTelefonoController,
                                keyboardType: TextInputType.phone,
                                enabled: !_isSaving,
                                decoration: const InputDecoration(
                                  labelText: 'Teléfono del conductor',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              AppTimeField(
                                controller: _horaSalidaController,
                                validator: _requiredText,
                                label: 'Hora de salida',
                                icon: Icons.schedule,
                                enabled: !_isSaving,
                              ),
                              const SizedBox(height: 12),
                              AppTimeField(
                                controller: _horaLlegadaController,
                                validator: _requiredText,
                                label: 'Hora estimada de llegada',
                                icon: Icons.access_time_outlined,
                                enabled: !_isSaving,
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                key: ValueKey<String>(_estado),
                                initialValue: _estado,
                                decoration: const InputDecoration(
                                  labelText: 'Estado logístico',
                                  prefixIcon: Icon(Icons.flag_outlined),
                                ),
                                items: AppLogisticsStatus.values.map((
                                  String status,
                                ) {
                                  return DropdownMenuItem<String>(
                                    value: status,
                                    child: Text(
                                      AppFormatters.labelFromKey(status),
                                    ),
                                  );
                                }).toList(),
                                onChanged: _isSaving
                                    ? null
                                    : (String? value) {
                                        if (value == null) {
                                          return;
                                        }

                                        setState(() {
                                          _estado = value;
                                        });
                                      },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _observacionesController,
                                enabled: !_isSaving,
                                minLines: 3,
                                maxLines: 5,
                                decoration: const InputDecoration(
                                  labelText: 'Observaciones logísticas',
                                  prefixIcon: Icon(Icons.notes_outlined),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () {
                                _save(
                                  event: event,
                                  currentLogistics: currentLogistics,
                                );
                              },
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          _isSaving ? 'Guardando...' : 'Guardar logística',
                        ),
                      ),
                    ],
                  ),
                );
              },
              loading: () {
                return const Center(child: CircularProgressIndicator());
              },
              error: (Object error, StackTrace stackTrace) {
                return Center(
                  child: Text('No se pudo cargar logística: $error'),
                );
              },
            );
          },
          loading: () {
            return const Center(child: CircularProgressIndicator());
          },
          error: (Object error, StackTrace stackTrace) {
            return Center(child: Text('No se pudo cargar evento: $error'));
          },
        ),
      ),
    );
  }
}
