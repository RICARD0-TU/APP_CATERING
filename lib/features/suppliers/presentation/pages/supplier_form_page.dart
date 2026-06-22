import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/documents/data/models/document_lookup_result_model.dart';
import 'package:catering_app/features/documents/presentation/providers/document_lookup_providers.dart';
import 'package:catering_app/features/suppliers/data/models/supplier_model.dart';
import 'package:catering_app/features/suppliers/presentation/providers/suppliers_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SupplierFormPage extends ConsumerStatefulWidget {
  const SupplierFormPage({this.supplierId, super.key});

  final String? supplierId;

  bool get isEditing {
    final String? id = supplierId;
    return id != null && id.trim().isNotEmpty;
  }

  @override
  ConsumerState<SupplierFormPage> createState() => _SupplierFormPageState();
}

class _SupplierFormPageState extends ConsumerState<SupplierFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _rucController = TextEditingController();
  final TextEditingController _razonSocialController = TextEditingController();
  final TextEditingController _contactoNombreController =
      TextEditingController();
  final TextEditingController _contactoTelefonoController =
      TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _direccionFiscalController =
      TextEditingController();
  final TextEditingController _estadoSunatController = TextEditingController();
  final TextEditingController _condicionSunatController =
      TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  String _rubro = 'mobiliario';
  String _estadoHomologacion = AppSupplierStatus.pendiente;
  bool _activo = true;
  bool _validadoPorApi = false;
  String _fuenteValidacion = '';
  DateTime? _fechaValidacion;
  bool _isSaving = false;
  bool _isValidatingRuc = false;
  bool _initialDataLoaded = false;

  static const List<String> _rubros = <String>[
    'mobiliario',
    'menaje',
    'bebidas',
    'cervezas',
    'alimentos',
    'decoracion',
    'sonido',
    'toldos',
    'transporte',
    'equipos_cocina',
    'limpieza',
    'otros',
  ];

  @override
  void dispose() {
    _rucController.dispose();
    _razonSocialController.dispose();
    _contactoNombreController.dispose();
    _contactoTelefonoController.dispose();
    _emailController.dispose();
    _direccionFiscalController.dispose();
    _estadoSunatController.dispose();
    _condicionSunatController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  void _loadInitialData(SupplierModel? supplier) {
    if (_initialDataLoaded) {
      return;
    }

    if (supplier != null) {
      _rucController.text = supplier.ruc;
      _razonSocialController.text = supplier.razonSocial;
      _contactoNombreController.text = supplier.contactoNombre;
      _contactoTelefonoController.text = supplier.contactoTelefono;
      _emailController.text = supplier.email;
      _direccionFiscalController.text = supplier.direccionFiscal;
      _estadoSunatController.text = supplier.estadoSunat;
      _condicionSunatController.text = supplier.condicionSunat;
      _observacionesController.text = supplier.observaciones;
      _validadoPorApi = supplier.validadoPorApi;
      _fuenteValidacion = supplier.fuenteValidacion;
      _fechaValidacion = supplier.fechaValidacion;
      _activo = supplier.activo;

      if (_rubros.contains(supplier.rubro)) {
        _rubro = supplier.rubro;
      }

      if (AppSupplierStatus.values.contains(supplier.estadoHomologacion)) {
        _estadoHomologacion = supplier.estadoHomologacion;
      }
    }

    _initialDataLoaded = true;
  }

  Future<void> _validateRuc() async {
    final String ruc = _rucController.text.trim();

    if (ruc.length != 11) {
      _showMessage('El RUC debe tener 11 dígitos.');
      return;
    }

    final User? currentUser = ref.read(authRepositoryProvider).currentUser;

    if (currentUser == null) {
      _showMessage('No se encontró una sesión activa.');
      return;
    }

    setState(() {
      _isValidatingRuc = true;
    });

    try {
      final DocumentLookupResultModel result = await ref
          .read(documentLookupRepositoryProvider)
          .lookupDocument(
            tipoDocumento: 'RUC',
            numeroDocumento: ruc,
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
        _razonSocialController.text = result.nombreORazonSocial;
        _direccionFiscalController.text = result.direccion;
        _estadoSunatController.text = result.estado;
        _condicionSunatController.text = result.condicion;
        _validadoPorApi = true;
        _fuenteValidacion = result.fuente;
        _fechaValidacion = DateTime.now();
        _estadoHomologacion = AppSupplierStatus.verificado;
      });

      _showMessage('RUC validado localmente y datos cargados.');
    } catch (error) {
      _showMessage('No se pudo validar el formato del RUC: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isValidatingRuc = false;
        });
      }
    }
  }

  Future<void> _save(SupplierModel? currentSupplier) async {
    final FormState? form = _formKey.currentState;

    if (form == null || !form.validate()) {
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

    final bool isNew = currentSupplier == null;

    final SupplierModel supplier = SupplierModel(
      id: currentSupplier?.id ?? '',
      ruc: _rucController.text.trim(),
      razonSocial: _razonSocialController.text.trim(),
      rubro: _rubro,
      contactoNombre: _contactoNombreController.text.trim(),
      contactoTelefono: _contactoTelefonoController.text.trim(),
      email: _emailController.text.trim(),
      direccionFiscal: _direccionFiscalController.text.trim(),
      estadoSunat: _estadoSunatController.text.trim(),
      condicionSunat: _condicionSunatController.text.trim(),
      validadoPorApi: _validadoPorApi,
      fuenteValidacion: _fuenteValidacion,
      estadoHomologacion: _estadoHomologacion,
      activo: _activo,
      observaciones: _observacionesController.text.trim(),
      creadoPor: currentSupplier?.creadoPor ?? currentUser.uid,
      actualizadoPor: currentUser.uid,
      fechaValidacion: _fechaValidacion,
      fechaCreacion: currentSupplier?.fechaCreacion,
      fechaActualizacion: null,
    );

    try {
      if (isNew) {
        await ref.read(suppliersRepositoryProvider).createSupplier(supplier);
      } else {
        await ref.read(suppliersRepositoryProvider).updateSupplier(supplier);
      }

      if (!mounted) {
        return;
      }

      _showMessage(
        isNew
            ? 'Proveedor registrado correctamente.'
            : 'Proveedor actualizado correctamente.',
      );

      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.suppliers);
      }
    } catch (error) {
      _showMessage('No se pudo guardar el proveedor: $error');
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

  String? _requiredRuc(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }

    if (text.length != 11) {
      return 'El RUC debe tener 11 dígitos.';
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

  void _clearValidationIfRucChanges(String value) {
    if (_validadoPorApi) {
      setState(() {
        _validadoPorApi = false;
        _fuenteValidacion = '';
        _fechaValidacion = null;
        _estadoSunatController.clear();
        _condicionSunatController.clear();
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
    final AsyncValue<SupplierModel?> supplierState = widget.isEditing
        ? ref.watch(supplierByIdProvider(widget.supplierId!))
        : const AsyncValue<SupplierModel?>.data(null);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Editar proveedor' : 'Registrar proveedor',
        ),
      ),
      body: SafeArea(
        child: supplierState.when(
          data: (SupplierModel? currentSupplier) {
            _loadInitialData(currentSupplier);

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
                            controller: _rucController,
                            validator: _requiredRuc,
                            enabled: !_isSaving && !_isValidatingRuc,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(11),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'RUC del proveedor',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            onChanged: _clearValidationIfRucChanges,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _isSaving || _isValidatingRuc
                                ? null
                                : _validateRuc,
                            icon: _isValidatingRuc
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.verified_outlined),
                            label: Text(
                              _isValidatingRuc
                                  ? 'Validando...'
                                  : 'Validar formato RUC',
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
                                      ? 'Proveedor validado localmente'
                                      : 'Proveedor pendiente de revision.',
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
                            controller: _razonSocialController,
                            validator: _requiredText,
                            enabled: !_isSaving,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Razón social',
                              prefixIcon: Icon(Icons.business_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _rubro,
                            decoration: const InputDecoration(
                              labelText: 'Rubro',
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                            items: _rubros.map((String rubro) {
                              return DropdownMenuItem<String>(
                                value: rubro,
                                child: Text(AppFormatters.labelFromKey(rubro)),
                              );
                            }).toList(),
                            onChanged: _isSaving
                                ? null
                                : (String? value) {
                                    if (value == null) {
                                      return;
                                    }

                                    setState(() {
                                      _rubro = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _direccionFiscalController,
                            enabled: !_isSaving,
                            minLines: 2,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Dirección fiscal',
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _estadoSunatController,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Estado registrado',
                              prefixIcon: Icon(Icons.flag_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _condicionSunatController,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Condicion registrada',
                              prefixIcon: Icon(Icons.fact_check_outlined),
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
                          TextFormField(
                            controller: _contactoNombreController,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Nombre de contacto',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _contactoTelefonoController,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Teléfono de contacto',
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
                            initialValue: _estadoHomologacion,
                            decoration: const InputDecoration(
                              labelText: 'Estado de homologación',
                              prefixIcon: Icon(Icons.verified_user_outlined),
                            ),
                            items: AppSupplierStatus.values.map((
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
                                      _estadoHomologacion = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Proveedor activo'),
                            subtitle: const Text(
                              'Si está inactivo, no debería usarse para nuevos eventos.',
                            ),
                            value: _activo,
                            onChanged: _isSaving
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _activo = value;
                                      if (!value) {
                                        _estadoHomologacion =
                                            AppSupplierStatus.inactivo;
                                      }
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
                            _save(currentSupplier);
                          },
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _isSaving ? 'Guardando...' : 'Guardar proveedor',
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
                  'No se pudo cargar el proveedor.\n$error',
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
