import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/app_time_field.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:catering_app/features/kitchen/data/models/event_production_model.dart';
import 'package:catering_app/features/kitchen/presentation/providers/kitchen_providers.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:catering_app/features/users/presentation/providers/users_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AssignKitchenPage extends ConsumerStatefulWidget {
  const AssignKitchenPage({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<AssignKitchenPage> createState() => _AssignKitchenPageState();
}

class _AssignKitchenPageState extends ConsumerState<AssignKitchenPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _horaDespachoController = TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  String? _selectedUserId;
  String _estado = AppKitchenStatus.pendiente;
  bool _isSaving = false;

  @override
  void dispose() {
    _horaDespachoController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  Future<void> _saveAssignment({
    required List<AppUserModel> kitchenUsers,
    required EventModel event,
    required EventProductionModel? currentProduction,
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

    final String? selectedUserId = _selectedUserId;

    if (selectedUserId == null) {
      _showMessage('Selecciona un responsable de cocina.');
      return;
    }

    final AppUserModel selectedUser = kitchenUsers.firstWhere(
      (AppUserModel user) => user.uid == selectedUserId,
    );

    setState(() {
      _isSaving = true;
    });

    final EventProductionModel production = EventProductionModel(
      eventId: widget.eventId,
      responsableId: selectedUser.uid,
      responsableNombre: selectedUser.nombreCompleto,
      estado: _estado,
      menu: event.menuGeneral,
      restricciones: event.restricciones,
      horaDespacho: _horaDespachoController.text.trim(),
      observaciones: _observacionesController.text.trim(),
      asignadoPor: currentUser.uid,
      fechaAsignacion: null,
      fechaActualizacion: null,
    );

    try {
      await ref
          .read(eventProductionRepositoryProvider)
          .assignKitchenToEvent(
            previousResponsableId: currentProduction?.responsableId ?? '',
            production: production,
          );

      if (!mounted) {
        return;
      }

      _showMessage('Responsable de cocina asignado correctamente.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/${widget.eventId}');
      }
    } catch (error) {
      _showMessage('No se pudo asignar cocina: $error');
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
    final AsyncValue<List<AppUserModel>> kitchenUsersState = ref.watch(
      kitchenUsersStreamProvider,
    );

    final AsyncValue<EventModel?> eventState = ref.watch(
      eventByIdStreamProvider(widget.eventId),
    );

    final AsyncValue<EventProductionModel?> productionState = ref.watch(
      eventProductionByEventProvider(widget.eventId),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Asignar cocina')),
      body: SafeArea(
        child: eventState.when(
          data: (EventModel? event) {
            if (event == null) {
              return const Center(child: Text('El evento no existe.'));
            }

            return kitchenUsersState.when(
              data: (List<AppUserModel> kitchenUsers) {
                if (kitchenUsers.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No existen usuarios de cocina activos.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return productionState.when(
                  data: (EventProductionModel? currentProduction) {
                    _selectedUserId ??= currentProduction?.responsableId;
                    if (currentProduction != null &&
                        _horaDespachoController.text.isEmpty) {
                      _horaDespachoController.text =
                          currentProduction.horaDespacho;
                    }
                    if (currentProduction != null &&
                        _observacionesController.text.isEmpty) {
                      _observacionesController.text =
                          currentProduction.observaciones;
                    }
                    _estado = currentProduction?.estado ?? _estado;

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
                                  Text('Invitados: ${event.numeroInvitados}'),
                                  Text('Menú: ${event.menuGeneral}'),
                                  Text(
                                    'Restricciones: ${event.restricciones.isEmpty ? 'Sin restricciones' : event.restricciones.join(', ')}',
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
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedUserId,
                                    decoration: const InputDecoration(
                                      labelText: 'Responsable de cocina',
                                      prefixIcon: Icon(Icons.person_outline),
                                    ),
                                    items: kitchenUsers.map((
                                      AppUserModel user,
                                    ) {
                                      return DropdownMenuItem<String>(
                                        value: user.uid,
                                        child: Text(user.nombreCompleto),
                                      );
                                    }).toList(),
                                    validator: (String? value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Selecciona un responsable.';
                                      }

                                      return null;
                                    },
                                    onChanged: _isSaving
                                        ? null
                                        : (String? value) {
                                            setState(() {
                                              _selectedUserId = value;
                                            });
                                          },
                                  ),
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<String>(
                                    initialValue: _estado,
                                    decoration: const InputDecoration(
                                      labelText: 'Estado inicial',
                                      prefixIcon: Icon(Icons.flag_outlined),
                                    ),
                                    items: AppKitchenStatus.values.map((
                                      String s,
                                    ) {
                                      return DropdownMenuItem<String>(
                                        value: s,
                                        child: Text(
                                          AppFormatters.labelFromKey(s),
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
                                  AppTimeField(
                                    controller: _horaDespachoController,
                                    validator: _requiredText,
                                    label: 'Hora de despacho',
                                    icon: Icons.schedule,
                                    enabled: !_isSaving,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _observacionesController,
                                    enabled: !_isSaving,
                                    minLines: 3,
                                    maxLines: 5,
                                    decoration: const InputDecoration(
                                      labelText: 'Observaciones de cocina',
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
                                    _saveAssignment(
                                      kitchenUsers: kitchenUsers,
                                      event: event,
                                      currentProduction: currentProduction,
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
                                : const Icon(Icons.restaurant),
                            label: Text(
                              _isSaving
                                  ? 'Asignando...'
                                  : 'Asignar responsable de cocina',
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
                      child: Text('No se pudo cargar producción: $error'),
                    );
                  },
                );
              },
              loading: () {
                return const Center(child: CircularProgressIndicator());
              },
              error: (Object error, StackTrace stackTrace) {
                return Center(
                  child: Text('No se pudo cargar usuarios cocina: $error'),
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
