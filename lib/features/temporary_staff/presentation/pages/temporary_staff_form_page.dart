import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/documents/data/models/document_lookup_result_model.dart';
import 'package:catering_app/features/documents/presentation/providers/document_lookup_providers.dart';
import 'package:catering_app/features/temporary_staff/data/models/temporary_staff_model.dart';
import 'package:catering_app/features/temporary_staff/presentation/providers/temporary_staff_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class TemporaryStaffFormPage extends ConsumerStatefulWidget {
  const TemporaryStaffFormPage({this.staffId, super.key});

  final String? staffId;

  bool get isEditing {
    final String? id = staffId;
    return id != null && id.trim().isNotEmpty;
  }

  @override
  ConsumerState<TemporaryStaffFormPage> createState() =>
      _TemporaryStaffFormPageState();
}

class _TemporaryStaffFormPageState
    extends ConsumerState<TemporaryStaffFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _dniController = TextEditingController();
  final TextEditingController _nombresController = TextEditingController();
  final TextEditingController _apellidosController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _tarifaBaseController = TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  String _funcion = 'mozo';
  String _estadoRegistro = AppTemporaryStaffStatus.pendiente;
  bool _activo = true;
  bool _validadoPorApi = false;
  bool _consentimientoTratamientoDatos = false;
  String _fuenteValidacion = '';
  DateTime? _fechaValidacion;
  bool _isSaving = false;
  bool _isValidatingDni = false;
  bool _initialDataLoaded = false;

  static const List<String> _funciones = <String>[
    'mozo',
    'bartender',
    'apoyo_cocina',
    'cargador',
    'supervisor',
    'limpieza',
    'logistica',
    'seguridad',
    'otro',
  ];

  @override
  void dispose() {
    _dniController.dispose();
    _nombresController.dispose();
    _apellidosController.dispose();
    _telefonoController.dispose();
    _emailController.dispose();
    _tarifaBaseController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  void _loadInitialData(TemporaryStaffModel? staff) {
    if (_initialDataLoaded) {
      return;
    }

    if (staff != null) {
      _dniController.text = staff.dni;
      _nombresController.text = staff.nombres;
      _apellidosController.text = staff.apellidos;
      _telefonoController.text = staff.telefono;
      _emailController.text = staff.email;
      _tarifaBaseController.text = _formatNumberForInput(staff.tarifaBase);
      _observacionesController.text = staff.observaciones;
      _validadoPorApi = staff.validadoPorApi;
      _fuenteValidacion = staff.fuenteValidacion;
      _fechaValidacion = staff.fechaValidacion;
      _consentimientoTratamientoDatos = staff.consentimientoTratamientoDatos;
      _activo = staff.activo;

      if (_funciones.contains(staff.funcion)) {
        _funcion = staff.funcion;
      }

      if (AppTemporaryStaffStatus.values.contains(staff.estadoRegistro)) {
        _estadoRegistro = staff.estadoRegistro;
      }
    } else {
      _tarifaBaseController.text = '0';
    }

    _initialDataLoaded = true;
  }

  String _formatNumberForInput(num value) {
    if (value % 1 == 0) {
      return value.toInt().toString();
    }

    return value.toString();
  }

  void _splitFullName(String fullName) {
    final List<String> parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.trim().isNotEmpty)
        .toList();

    if (parts.length >= 4) {
      _nombresController.text = '${parts[0]} ${parts[1]}';
      _apellidosController.text = parts.sublist(2).join(' ');
      return;
    }

    if (parts.length == 3) {
      _nombresController.text = parts.first;
      _apellidosController.text = parts.sublist(1).join(' ');
      return;
    }

    _nombresController.text = fullName;
    _apellidosController.text = '';
  }

  Future<void> _validateDni() async {
    final String dni = _dniController.text.trim();

    if (dni.length != 8) {
      _showMessage('El DNI debe tener 8 dígitos.');
      return;
    }

    final User? currentUser = ref.read(authRepositoryProvider).currentUser;

    if (currentUser == null) {
      _showMessage('No se encontró una sesión activa.');
      return;
    }

    setState(() {
      _isValidatingDni = true;
    });

    try {
      final DocumentLookupResultModel result = await ref
          .read(documentLookupRepositoryProvider)
          .lookupDocument(
            tipoDocumento: 'DNI',
            numeroDocumento: dni,
            consultadoPor: currentUser.uid,
          );

      await ref.read(documentLookupRepositoryProvider).saveValidation(result);

      if (!mounted) {
        return;
      }

      if (!result.validado) {
        setState(() {
          _validadoPorApi = false;
          _fuenteValidacion = result.fuente;
          _fechaValidacion = DateTime.now();
        });

        _showMessage(result.mensaje);
        return;
      }

      setState(() {
        _splitFullName(result.nombreORazonSocial);
        _validadoPorApi = true;
        _fuenteValidacion = result.fuente;
        _fechaValidacion = DateTime.now();
        _estadoRegistro = AppTemporaryStaffStatus.verificado;
      });

      _showMessage('DNI validado y datos cargados.');
    } catch (error) {
      _showMessage('No se pudo validar el DNI: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isValidatingDni = false;
        });
      }
    }
  }

  Future<void> _save(TemporaryStaffModel? currentStaff) async {
    final FormState? form = _formKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    if (!_consentimientoTratamientoDatos) {
      _showMessage(
        'Debes registrar el consentimiento de tratamiento de datos.',
      );
      return;
    }

    final User? currentUser = ref.read(authRepositoryProvider).currentUser;

    if (currentUser == null) {
      _showMessage('No se encontró una sesión activa.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final bool isNew = currentStaff == null;

    final TemporaryStaffModel staff = TemporaryStaffModel(
      id: currentStaff?.id ?? '',
      dni: _dniController.text.trim(),
      nombres: _nombresController.text.trim(),
      apellidos: _apellidosController.text.trim(),
      telefono: _telefonoController.text.trim(),
      email: _emailController.text.trim(),
      funcion: _funcion,
      tarifaBase: AppFormatters.parseDecimal(_tarifaBaseController.text),
      validadoPorApi: _validadoPorApi,
      fuenteValidacion: _fuenteValidacion,
      estadoRegistro: _estadoRegistro,
      consentimientoTratamientoDatos: _consentimientoTratamientoDatos,
      activo: _activo,
      observaciones: _observacionesController.text.trim(),
      creadoPor: currentStaff?.creadoPor ?? currentUser.uid,
      actualizadoPor: currentUser.uid,
      fechaValidacion: _fechaValidacion,
      fechaCreacion: currentStaff?.fechaCreacion,
      fechaActualizacion: null,
    );

    try {
      if (isNew) {
        await ref
            .read(temporaryStaffRepositoryProvider)
            .createTemporaryStaff(staff);
      } else {
        await ref
            .read(temporaryStaffRepositoryProvider)
            .updateTemporaryStaff(staff);
      }

      if (!mounted) {
        return;
      }

      _showMessage(
        isNew
            ? 'Personal temporal registrado correctamente.'
            : 'Personal temporal actualizado correctamente.',
      );

      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.temporaryStaff);
      }
    } catch (error) {
      _showMessage('No se pudo guardar el personal temporal: $error');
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

  String? _requiredDni(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }

    if (text.length != 8) {
      return 'El DNI debe tener 8 dígitos.';
    }

    return null;
  }

  String? _optionalNonNegativeNumber(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    if (!AppFormatters.isValidDecimalInput(text)) {
      return 'Ingresa un número válido mayor o igual a cero.';
    }

    final num number = AppFormatters.parseDecimal(text);

    if (number < 0) {
      return 'Ingresa un número válido mayor o igual a cero.';
    }

    return null;
  }

  String? _optionalEmail(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return null;
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return 'Ingresa un correo electrónico válido.';
    }

    return null;
  }

  void _clearValidationIfDniChanges(String value) {
    if (_validadoPorApi) {
      setState(() {
        _validadoPorApi = false;
        _fuenteValidacion = '';
        _fechaValidacion = null;
      });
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
    final AsyncValue<TemporaryStaffModel?> staffState = widget.isEditing
        ? ref.watch(temporaryStaffByIdProvider(widget.staffId!))
        : const AsyncValue<TemporaryStaffModel?>.data(null);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing
              ? 'Editar personal temporal'
              : 'Registrar personal temporal',
        ),
      ),
      body: SafeArea(
        child: staffState.when(
          data: (TemporaryStaffModel? currentStaff) {
            _loadInitialData(currentStaff);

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
                            controller: _dniController,
                            validator: _requiredDni,
                            enabled: !_isSaving && !_isValidatingDni,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(8),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'DNI',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            onChanged: _clearValidationIfDniChanges,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _isSaving || _isValidatingDni
                                ? null
                                : _validateDni,
                            icon: _isValidatingDni
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.verified_outlined),
                            label: Text(
                              _isValidatingDni ? 'Validando...' : 'Validar DNI',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: <Widget>[
                              Icon(
                                _validadoPorApi
                                    ? Icons.check_circle_outline
                                    : Icons.info_outline,
                                color: _validadoPorApi
                                    ? Colors.green.shade700
                                    : Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _validadoPorApi
                                      ? 'DNI validado correctamente'
                                      : 'Personal pendiente de validación.',
                                ),
                              ),
                            ],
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
                            controller: _nombresController,
                            validator: _requiredText,
                            enabled: !_isSaving,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Nombres',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _apellidosController,
                            enabled: !_isSaving,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Apellidos',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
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
                          TextFormField(
                            controller: _telefonoController,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Teléfono',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _emailController,
                            validator: _optionalEmail,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Correo electrónico',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _tarifaBaseController,
                            validator: _optionalNonNegativeNumber,
                            enabled: !_isSaving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: <TextInputFormatter>[
                              DecimalTextInputFormatter(decimalDigits: 2),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Tarifa base',
                              hintText: 'Ejemplo: 80',
                              prefixText: 'S/ ',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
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
                            initialValue: _estadoRegistro,
                            decoration: const InputDecoration(
                              labelText: 'Estado del registro',
                              prefixIcon: Icon(Icons.verified_user_outlined),
                            ),
                            items: AppTemporaryStaffStatus.values.map((
                              String status,
                            ) {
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
                                      _estadoRegistro = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Personal activo'),
                            subtitle: const Text(
                              'Si está inactivo, no debería asignarse a nuevos eventos.',
                            ),
                            value: _activo,
                            onChanged: _isSaving
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _activo = value;
                                      if (!value) {
                                        _estadoRegistro =
                                            AppTemporaryStaffStatus.inactivo;
                                      }
                                    });
                                  },
                          ),
                          const Divider(),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Consentimiento de tratamiento de datos',
                            ),
                            subtitle: const Text(
                              'Confirma que la persona autorizó el registro de sus datos para fines operativos del evento.',
                            ),
                            value: _consentimientoTratamientoDatos,
                            onChanged: _isSaving
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _consentimientoTratamientoDatos = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _observacionesController,
                            enabled: !_isSaving,
                            minLines: 3,
                            maxLines: 6,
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
                            _save(currentStaff);
                          },
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _isSaving ? 'Guardando...' : 'Guardar personal',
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
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudo cargar el personal temporal.\n$error',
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
