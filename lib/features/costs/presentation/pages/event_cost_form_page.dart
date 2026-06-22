import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/costs/data/models/event_cost_model.dart';
import 'package:catering_app/features/costs/presentation/providers/costs_providers.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:catering_app/features/suppliers/data/models/supplier_model.dart';
import 'package:catering_app/features/suppliers/presentation/providers/suppliers_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class EventCostFormPage extends ConsumerStatefulWidget {
  const EventCostFormPage({required this.eventId, this.costId, super.key});

  final String eventId;
  final String? costId;

  bool get isEditing {
    final String? id = costId;
    return id != null && id.trim().isNotEmpty;
  }

  @override
  ConsumerState<EventCostFormPage> createState() => _EventCostFormPageState();
}

class _EventCostFormPageState extends ConsumerState<EventCostFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _montoController = TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  String _tipo = AppCostType.proveedor;
  String _estado = AppCostStatus.registrado;
  String _selectedSupplierId = '';
  String _selectedSupplierName = '';
  DateTime _fechaCosto = DateTime.now();
  bool _isSaving = false;
  bool _initialDataLoaded = false;

  @override
  void dispose() {
    _descripcionController.dispose();
    _montoController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  void _loadInitialData(EventCostModel? cost) {
    if (_initialDataLoaded) {
      return;
    }

    if (cost != null) {
      _descripcionController.text = cost.descripcion;
      _montoController.text = _formatNumberForInput(cost.monto);
      _observacionesController.text = cost.observaciones;
      _selectedSupplierId = cost.proveedorId;
      _selectedSupplierName = cost.proveedorNombreSnapshot;
      _fechaCosto = cost.fechaCosto ?? DateTime.now();

      if (AppCostType.values.contains(cost.tipo)) {
        _tipo = cost.tipo;
      }

      if (AppCostStatus.values.contains(cost.estado)) {
        _estado = cost.estado;
      }
    }

    _initialDataLoaded = true;
  }

  String _formatNumberForInput(num value) {
    if (value % 1 == 0) {
      return value.toInt().toString();
    }

    return value.toString();
  }

  Future<void> _selectDate() async {
    final DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: _fechaCosto,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 3),
    );

    if (selectedDate == null) {
      return;
    }

    setState(() {
      _fechaCosto = selectedDate;
    });
  }

  Future<void> _save({
    required EventModel event,
    required EventCostModel? currentCost,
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

    setState(() {
      _isSaving = true;
    });

    final bool isNew = currentCost == null;

    final EventCostModel cost = EventCostModel(
      id: currentCost?.id ?? '',
      eventId: widget.eventId,
      tipo: _tipo,
      proveedorId: _tipo == AppCostType.proveedor ? _selectedSupplierId : '',
      proveedorNombreSnapshot: _tipo == AppCostType.proveedor
          ? _selectedSupplierName
          : '',
      descripcion: _descripcionController.text.trim(),
      monto: AppFormatters.parseDecimal(_montoController.text),
      estado: _estado,
      observaciones: _observacionesController.text.trim(),
      creadoPor: currentCost?.creadoPor ?? currentUser.uid,
      actualizadoPor: currentUser.uid,
      fechaCosto: _fechaCosto,
      fechaCreacion: currentCost?.fechaCreacion,
      fechaActualizacion: null,
    );

    try {
      if (isNew) {
        await ref.read(eventCostsRepositoryProvider).createCost(cost);
      } else {
        await ref.read(eventCostsRepositoryProvider).updateCost(cost);
      }

      if (!mounted) {
        return;
      }

      _showMessage(
        isNew
            ? 'Costo registrado correctamente.'
            : 'Costo actualizado correctamente.',
      );

      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/${event.id}');
      }
    } catch (error) {
      _showMessage('No se pudo guardar el costo: $error');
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

  String? _requiredAmount(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }

    if (!AppFormatters.isValidDecimalInput(text)) {
      return 'Ingresa un monto válido mayor a cero.';
    }

    final num amount = AppFormatters.parseDecimal(text);

    if (amount <= 0) {
      return 'Ingresa un monto válido mayor a cero.';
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

    final AsyncValue<EventCostModel?> costState = widget.isEditing
        ? ref.watch(eventCostByIdProvider('${widget.eventId}|${widget.costId}'))
        : const AsyncValue<EventCostModel?>.data(null);

    final AsyncValue<List<SupplierModel>> suppliersState = ref.watch(
      suppliersStreamProvider,
    );

    final String selectedDateText = DateFormat(
      'dd/MM/yyyy',
    ).format(_fechaCosto);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Editar costo' : 'Registrar costo'),
      ),
      body: SafeArea(
        child: eventState.when(
          data: (EventModel? event) {
            if (event == null) {
              return const Center(child: Text('El evento no existe.'));
            }

            return costState.when(
              data: (EventCostModel? currentCost) {
                _loadInitialData(currentCost);

                return suppliersState.when(
                  data: (List<SupplierModel> suppliers) {
                    final Set<String> supplierIds = suppliers
                        .map((SupplierModel supplier) => supplier.id)
                        .toSet();

                    final String dropdownSupplierValue =
                        supplierIds.contains(_selectedSupplierId)
                        ? _selectedSupplierId
                        : '';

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
                                  Text('Evento: ${event.tipoEvento}'),
                                  Text('Dirección: ${event.direccion}'),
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
                                    initialValue: _tipo,
                                    decoration: const InputDecoration(
                                      labelText: 'Tipo de costo',
                                      prefixIcon: Icon(Icons.category_outlined),
                                    ),
                                    items: AppCostType.values.map((
                                      String type,
                                    ) {
                                      return DropdownMenuItem<String>(
                                        value: type,
                                        child: Text(
                                          AppFormatters.labelFromKey(type),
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
                                              _tipo = value;
                                            });
                                          },
                                  ),
                                  if (_tipo ==
                                      AppCostType.proveedor) ...<Widget>[
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<String>(
                                      initialValue: dropdownSupplierValue,
                                      decoration: const InputDecoration(
                                        labelText: 'Proveedor asociado',
                                        prefixIcon: Icon(
                                          Icons.business_outlined,
                                        ),
                                      ),
                                      items: <DropdownMenuItem<String>>[
                                        const DropdownMenuItem<String>(
                                          value: '',
                                          child: Text('Sin proveedor'),
                                        ),
                                        ...suppliers.map((
                                          SupplierModel supplier,
                                        ) {
                                          return DropdownMenuItem<String>(
                                            value: supplier.id,
                                            child: Text(
                                              supplier.razonSocial.isEmpty
                                                  ? supplier.ruc
                                                  : supplier.razonSocial,
                                            ),
                                          );
                                        }),
                                      ],
                                      onChanged: _isSaving
                                          ? null
                                          : (String? value) {
                                              if (value == null) {
                                                return;
                                              }

                                              final SupplierModel? supplier =
                                                  suppliers
                                                      .where(
                                                        (SupplierModel item) =>
                                                            item.id == value,
                                                      )
                                                      .firstOrNull;

                                              setState(() {
                                                _selectedSupplierId = value;
                                                _selectedSupplierName =
                                                    supplier?.razonSocial ?? '';
                                              });
                                            },
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _descripcionController,
                                    validator: _requiredText,
                                    enabled: !_isSaving,
                                    decoration: const InputDecoration(
                                      labelText: 'Descripción',
                                      hintText:
                                          'Ejemplo: alquiler de mesas y sillas',
                                      prefixIcon: Icon(
                                        Icons.description_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _montoController,
                                    validator: _requiredAmount,
                                    enabled: !_isSaving,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    inputFormatters: <TextInputFormatter>[
                                      DecimalTextInputFormatter(),
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Monto',
                                      hintText: '350.00',
                                      prefixText: 'S/ ',
                                      prefixIcon: Icon(Icons.payments_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    onPressed: _isSaving ? null : _selectDate,
                                    icon: const Icon(Icons.calendar_today),
                                    label: Text(
                                      'Fecha del costo: $selectedDateText',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<String>(
                                    initialValue: _estado,
                                    decoration: const InputDecoration(
                                      labelText: 'Estado',
                                      prefixIcon: Icon(Icons.flag_outlined),
                                    ),
                                    items: AppCostStatus.values.map((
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
                                    _save(
                                      event: event,
                                      currentCost: currentCost,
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
                              _isSaving ? 'Guardando...' : 'Guardar costo',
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
                      child: Text('No se pudieron cargar proveedores: $error'),
                    );
                  },
                );
              },
              loading: () {
                return const Center(child: CircularProgressIndicator());
              },
              error: (Object error, StackTrace stackTrace) {
                return Center(
                  child: Text('No se pudo cargar el costo: $error'),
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
