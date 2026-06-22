import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/app_time_field.dart';
import 'package:flutter/services.dart';
import 'package:catering_app/features/staff/data/models/event_staff_model.dart';
import 'package:catering_app/features/staff/presentation/providers/staff_providers.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:catering_app/features/users/presentation/providers/users_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AssignStaffPage extends ConsumerStatefulWidget {
  const AssignStaffPage({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<AssignStaffPage> createState() => _AssignStaffPageState();
}

class _AssignStaffPageState extends ConsumerState<AssignStaffPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _horaIngresoController = TextEditingController();
  final TextEditingController _horaSalidaController = TextEditingController();
  final TextEditingController _pagoController = TextEditingController();
  final TextEditingController _vestimentaController = TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  String? _selectedUserId;
  String _funcion = 'mozo';
  bool _isSaving = false;

  static const List<String> _funciones = <String>[
    'mozo',
    'bartender',
    'jefe_de_salon',
    'apoyo_montaje',
    'limpieza',
    'chofer',
    'cocinero',
  ];

  @override
  void dispose() {
    _horaIngresoController.dispose();
    _horaSalidaController.dispose();
    _pagoController.dispose();
    _vestimentaController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  Future<void> _saveAssignment(List<AppUserModel> staffUsers) async {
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
      _showMessage('Selecciona un miembro del staff.');
      return;
    }

    final AppUserModel selectedUser = staffUsers.firstWhere(
      (AppUserModel user) => user.uid == selectedUserId,
    );

    if (_hasInvalidSchedule()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final EventStaffModel assignment = EventStaffModel(
      eventId: widget.eventId,
      usuarioId: selectedUser.uid,
      nombreSnapshot: selectedUser.nombreCompleto,
      funcion: _funcion,
      horaIngreso: _horaIngresoController.text.trim(),
      horaSalidaEstimada: _horaSalidaController.text.trim(),
      pagoAcordado: AppFormatters.parseDecimal(_pagoController.text),
      vestimenta: _vestimentaController.text.trim(),
      observaciones: _observacionesController.text.trim(),
      checkInRealizado: false,
      checkInHoraServidor: null,
      checkInLatitud: null,
      checkInLongitud: null,
      checkOutRealizado: false,
      checkOutHoraServidor: null,
      checkOutLatitud: null,
      checkOutLongitud: null,
      estado: AppStaffEventStatus.asignado,
      asignadoPor: currentUser.uid,
      fechaAsignacion: null,
      fechaActualizacion: null,
    );

    try {
      await ref
          .read(eventStaffRepositoryProvider)
          .assignStaffToEvent(eventId: widget.eventId, assignment: assignment);

      if (!mounted) {
        return;
      }

      _showMessage('Staff asignado correctamente.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/${widget.eventId}');
      }
    } catch (error) {
      _showMessage('No se pudo asignar el staff: $error');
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

  String? _validatePayment(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    if (!AppFormatters.isValidDecimalInput(text)) {
      return 'Ingresa un monto válido.';
    }

    final num amount = AppFormatters.parseDecimal(text);

    if (amount < 0) {
      return 'Ingresa un monto válido.';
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
    if (_horaSalidaController.text.trim().isEmpty) {
      return false;
    }

    final int? start = _parseTimeToMinutes(_horaIngresoController.text);
    final int? end = _parseTimeToMinutes(_horaSalidaController.text);

    if (start == null || end == null) {
      _showMessage('Revisa las horas de ingreso y salida.');
      return true;
    }

    if (end < start) {
      _showMessage('La salida estimada no puede ser anterior al ingreso.');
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
    final AsyncValue<List<AppUserModel>> staffUsersState = ref.watch(
      staffUsersStreamProvider,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Asignar staff')),
      body: SafeArea(
        child: staffUsersState.when(
          data: (List<AppUserModel> staffUsers) {
            if (staffUsers.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No existen usuarios staff activos. Crea usuarios staff antes de asignarlos a eventos.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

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
                          DropdownButtonFormField<String>(
                            initialValue: _selectedUserId,
                            decoration: const InputDecoration(
                              labelText: 'Miembro del staff',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            items: staffUsers.map((AppUserModel user) {
                              return DropdownMenuItem<String>(
                                value: user.uid,
                                child: Text(user.nombreCompleto),
                              );
                            }).toList(),
                            validator: (String? value) {
                              if (value == null || value.isEmpty) {
                                return 'Selecciona un miembro del staff.';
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
                            initialValue: _funcion,
                            decoration: const InputDecoration(
                              labelText: 'Función',
                              prefixIcon: Icon(Icons.work_outline),
                            ),
                            items: _funciones.map((String funcion) {
                              return DropdownMenuItem<String>(
                                value: funcion,
                                child: Text(
                                  AppFormatters.labelFromKey(funcion),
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
                                      _funcion = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          AppTimeField(
                            controller: _horaIngresoController,
                            validator: _requiredText,
                            label: 'Hora de ingreso',
                            icon: Icons.login_outlined,
                            enabled: !_isSaving,
                          ),
                          const SizedBox(height: 12),
                          AppTimeField(
                            controller: _horaSalidaController,
                            label: 'Hora de salida estimada',
                            icon: Icons.logout_outlined,
                            enabled: !_isSaving,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _pagoController,
                            validator: _validatePayment,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: <TextInputFormatter>[
                              DecimalTextInputFormatter(),
                            ],
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Pago acordado',
                              hintText: 'Opcional',
                              prefixText: 'S/ ',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _vestimentaController,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Vestimenta',
                              hintText:
                                  'Ejemplo: camisa blanca y pantalón negro',
                              prefixIcon: Icon(Icons.checkroom_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _observacionesController,
                            enabled: !_isSaving,
                            minLines: 3,
                            maxLines: 5,
                            decoration: const InputDecoration(
                              labelText: 'Observaciones',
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
                            _saveAssignment(staffUsers);
                          },
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.person_add_alt_1),
                    label: Text(_isSaving ? 'Asignando...' : 'Asignar staff'),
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
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudo cargar el staff.\n$error',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
