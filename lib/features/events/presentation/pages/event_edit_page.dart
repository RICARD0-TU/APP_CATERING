import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/app_time_field.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/event_admin_providers.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class EventEditPage extends ConsumerStatefulWidget {
  const EventEditPage({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<EventEditPage> createState() => _EventEditPageState();
}

class _EventEditPageState extends ConsumerState<EventEditPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _clienteNombreController =
      TextEditingController();
  final TextEditingController _clienteTelefonoController =
      TextEditingController();
  final TextEditingController _tipoEventoController = TextEditingController();
  final TextEditingController _numeroInvitadosController =
      TextEditingController();
  final TextEditingController _horaMontajeController = TextEditingController();
  final TextEditingController _horaServicioController = TextEditingController();
  final TextEditingController _horaDesmontajeController =
      TextEditingController();
  final TextEditingController _direccionController = TextEditingController();
  final TextEditingController _latitudController = TextEditingController();
  final TextEditingController _longitudController = TextEditingController();
  final TextEditingController _menuGeneralController = TextEditingController();
  final TextEditingController _restriccionesController =
      TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  DateTime? _fechaEvento;
  String _estado = AppEventStatus.confirmado;
  bool _isSaving = false;
  bool _isLocating = false;
  bool _initialDataLoaded = false;

  @override
  void dispose() {
    _clienteNombreController.dispose();
    _clienteTelefonoController.dispose();
    _tipoEventoController.dispose();
    _numeroInvitadosController.dispose();
    _horaMontajeController.dispose();
    _horaServicioController.dispose();
    _horaDesmontajeController.dispose();
    _direccionController.dispose();
    _latitudController.dispose();
    _longitudController.dispose();
    _menuGeneralController.dispose();
    _restriccionesController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  void _loadInitialData(EventModel event) {
    if (_initialDataLoaded) {
      return;
    }

    _clienteNombreController.text = event.clienteNombre;
    _clienteTelefonoController.text = event.clienteTelefono;
    _tipoEventoController.text = event.tipoEvento;
    _numeroInvitadosController.text = event.numeroInvitados.toString();
    _horaMontajeController.text = event.horaMontaje;
    _horaServicioController.text = event.horaServicio;
    _horaDesmontajeController.text = event.horaDesmontaje;
    _direccionController.text = event.direccion;
    _latitudController.text = event.latitud?.toString() ?? '';
    _longitudController.text = event.longitud?.toString() ?? '';
    _menuGeneralController.text = event.menuGeneral;
    _restriccionesController.text = event.restricciones.join(', ');
    _observacionesController.text = event.observacionesInternas;
    _fechaEvento = event.fechaEvento;

    if (AppEventStatus.values.contains(event.estado)) {
      _estado = event.estado;
    }

    _initialDataLoaded = true;
  }

  Future<void> _selectDate() async {
    final DateTime initialDate = _fechaEvento ?? DateTime.now();

    final DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 3),
    );

    if (selectedDate == null) {
      return;
    }

    setState(() {
      _fechaEvento = selectedDate;
    });
  }

  List<String> _parseRestrictions(String value) {
    return value
        .split(',')
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty)
        .toList();
  }

  Future<void> _save(EventModel event) async {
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

    try {
      await ref
          .read(eventAdminRepositoryProvider)
          .updateEventDetails(
            currentEvent: event,
            clienteNombre: _clienteNombreController.text.trim(),
            clienteTelefono: _clienteTelefonoController.text.trim(),
            tipoEvento: _tipoEventoController.text.trim(),
            numeroInvitados:
                int.tryParse(_numeroInvitadosController.text.trim()) ?? 0,
            fechaEvento: _fechaEvento,
            horaMontaje: _horaMontajeController.text.trim(),
            horaServicio: _horaServicioController.text.trim(),
            horaDesmontaje: _horaDesmontajeController.text.trim(),
            direccion: _direccionController.text.trim(),
            latitud: _parseOptionalDouble(_latitudController.text),
            longitud: _parseOptionalDouble(_longitudController.text),
            menuGeneral: _menuGeneralController.text.trim(),
            restricciones: _parseRestrictions(_restriccionesController.text),
            observacionesInternas: _observacionesController.text.trim(),
            estado: _estado,
            updatedBy: currentUser.uid,
          );

      if (!mounted) {
        return;
      }

      _showMessage('Evento actualizado correctamente.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/${event.id}');
      }
    } catch (error) {
      _showMessage('No se pudo actualizar el evento: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _fillCurrentLocation() async {
    setState(() {
      _isLocating = true;
    });

    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _showMessage('Activa la ubicacion del dispositivo.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        _showMessage('Permiso de ubicacion denegado.');
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        _showMessage('Permiso denegado permanentemente. Activalo en ajustes.');
        return;
      }

      const LocationSettings settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      );
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: settings,
      );

      _latitudController.text = position.latitude.toStringAsFixed(6);
      _longitudController.text = position.longitude.toStringAsFixed(6);
      _showMessage('Coordenadas calculadas dentro de la app.');
    } catch (error) {
      _showMessage('No se pudo calcular la ubicacion: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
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

  String? _requiredTime(String? value) {
    return _requiredText(value);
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
    final int? montage = _parseTimeToMinutes(_horaMontajeController.text);
    final int? service = _parseTimeToMinutes(_horaServicioController.text);
    final int? teardown = _parseTimeToMinutes(_horaDesmontajeController.text);

    if (montage == null || service == null || teardown == null) {
      _showMessage('Completa los horarios del evento.');
      return true;
    }

    if (service < montage) {
      _showMessage('La hora de servicio no puede ser anterior al montaje.');
      return true;
    }

    if (teardown < service) {
      _showMessage('La hora de desmontaje no puede ser anterior al servicio.');
      return true;
    }

    return false;
  }

  String? _requiredPositiveInteger(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }

    final int? number = int.tryParse(text);

    if (number == null || number <= 0) {
      return 'Ingresa un número mayor a cero.';
    }

    return null;
  }

  double? _parseOptionalDouble(String value) {
    final String text = value.trim().replaceAll(',', '.');

    if (text.isEmpty) {
      return null;
    }

    return double.tryParse(text);
  }

  String? _validateLatitude(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty && _longitudController.text.trim().isEmpty) {
      return null;
    }

    final double? latitude = _parseOptionalDouble(text);

    if (latitude == null || latitude < -90 || latitude > 90) {
      return 'Latitud inválida.';
    }

    if (_longitudController.text.trim().isEmpty) {
      return 'Agrega también la longitud.';
    }

    return null;
  }

  String? _validateLongitude(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty && _latitudController.text.trim().isEmpty) {
      return null;
    }

    final double? longitude = _parseOptionalDouble(text);

    if (longitude == null || longitude < -180 || longitude > 180) {
      return 'Longitud inválida.';
    }

    if (_latitudController.text.trim().isEmpty) {
      return 'Agrega también la latitud.';
    }

    return null;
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

    final String dateText = _fechaEvento == null
        ? 'Seleccionar fecha'
        : DateFormat('dd/MM/yyyy').format(_fechaEvento!);

    return Scaffold(
      appBar: AppBar(title: const Text('Editar evento')),
      body: SafeArea(
        child: eventState.when(
          data: (EventModel? event) {
            if (event == null) {
              return const Center(child: Text('El evento no existe.'));
            }

            _loadInitialData(event);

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
                        children: <Widget>[
                          TextFormField(
                            controller: _clienteNombreController,
                            validator: _requiredText,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Cliente',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _clienteTelefonoController,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Teléfono del cliente',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _tipoEventoController,
                            validator: _requiredText,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Tipo de evento',
                              prefixIcon: Icon(Icons.event_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _numeroInvitadosController,
                            validator: _requiredPositiveInteger,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Número de invitados',
                              prefixIcon: Icon(Icons.groups_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _isSaving ? null : _selectDate,
                            icon: const Icon(Icons.calendar_today),
                            label: Text(dateText),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _estado,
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
                          AppTimeField(
                            controller: _horaMontajeController,
                            label: 'Hora de montaje',
                            icon: Icons.schedule,
                            enabled: !_isSaving,
                            validator: _requiredTime,
                          ),
                          const SizedBox(height: 12),
                          AppTimeField(
                            controller: _horaServicioController,
                            label: 'Hora de servicio',
                            icon: Icons.room_service_outlined,
                            enabled: !_isSaving,
                            validator: _requiredTime,
                          ),
                          const SizedBox(height: 12),
                          AppTimeField(
                            controller: _horaDesmontajeController,
                            label: 'Hora de desmontaje',
                            icon: Icons.access_time_outlined,
                            enabled: !_isSaving,
                            validator: _requiredTime,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _direccionController,
                            validator: _requiredText,
                            enabled: !_isSaving,
                            minLines: 2,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Dirección',
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: TextFormField(
                                  controller: _latitudController,
                                  validator: _validateLatitude,
                                  enabled: !_isSaving,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Latitud',
                                    hintText: '-12.0464',
                                    prefixIcon: Icon(
                                      Icons.my_location_outlined,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _longitudController,
                                  validator: _validateLongitude,
                                  enabled: !_isSaving,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Longitud',
                                    hintText: '-77.0428',
                                    prefixIcon: Icon(Icons.explore_outlined),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _isSaving || _isLocating
                                ? null
                                : _fillCurrentLocation,
                            icon: _isLocating
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.my_location_outlined),
                            label: Text(
                              _isLocating
                                  ? 'Calculando ubicacion...'
                                  : 'Usar mi ubicacion actual',
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Opcional: ayuda a calcular ruta, distancia y tiempo dentro de la app.',
                            style: TextStyle(fontSize: 12),
                          ),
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
                            controller: _menuGeneralController,
                            enabled: !_isSaving,
                            minLines: 3,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Menú general',
                              prefixIcon: Icon(Icons.restaurant_menu),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _restriccionesController,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Restricciones',
                              hintText: 'Separar por comas',
                              prefixIcon: Icon(Icons.warning_amber_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _observacionesController,
                            enabled: !_isSaving,
                            minLines: 3,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Observaciones internas',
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
                            _save(event);
                          },
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_isSaving ? 'Guardando...' : 'Guardar cambios'),
                  ),
                ],
              ),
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
