import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:catering_app/features/inventory/data/models/event_inventory_item_model.dart';
import 'package:catering_app/features/inventory/presentation/providers/inventory_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventInventoryFormPage extends ConsumerStatefulWidget {
  const EventInventoryFormPage({required this.eventId, this.itemId, super.key});

  final String eventId;
  final String? itemId;

  bool get isEditing {
    final String? id = itemId;
    return id != null && id.trim().isNotEmpty;
  }

  @override
  ConsumerState<EventInventoryFormPage> createState() =>
      _EventInventoryFormPageState();
}

class _EventInventoryFormPageState
    extends ConsumerState<EventInventoryFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _unidadController = TextEditingController();
  final TextEditingController _cantidadPlanificadaController =
      TextEditingController();
  final TextEditingController _cantidadCargadaController =
      TextEditingController();
  final TextEditingController _cantidadRetornadaController =
      TextEditingController();
  final TextEditingController _costoUnitarioController =
      TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  String _categoria = 'menaje';
  String _estado = AppInventoryStatus.pendiente;
  bool _isSaving = false;
  bool _initialDataLoaded = false;

  static const List<String> _categorias = <String>[
    'menaje',
    'mobiliario',
    'equipos',
    'alimentos',
    'bebidas',
    'decoracion',
    'otros',
  ];

  @override
  void dispose() {
    _nombreController.dispose();
    _unidadController.dispose();
    _cantidadPlanificadaController.dispose();
    _cantidadCargadaController.dispose();
    _cantidadRetornadaController.dispose();
    _costoUnitarioController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  void _loadInitialData(EventInventoryItemModel? item) {
    if (_initialDataLoaded) {
      return;
    }

    if (item != null) {
      _nombreController.text = item.nombre;
      _unidadController.text = item.unidad;
      _cantidadPlanificadaController.text = _formatNumberForInput(
        item.cantidadPlanificada,
      );
      _cantidadCargadaController.text = _formatNumberForInput(
        item.cantidadCargada,
      );
      _cantidadRetornadaController.text = _formatNumberForInput(
        item.cantidadRetornada,
      );
      _costoUnitarioController.text = _formatNumberForInput(item.costoUnitario);
      _observacionesController.text = item.observaciones;

      if (_categorias.contains(item.categoria)) {
        _categoria = item.categoria;
      }

      if (AppInventoryStatus.values.contains(item.estado)) {
        _estado = item.estado;
      }
    } else {
      _cantidadPlanificadaController.text = '0';
      _cantidadCargadaController.text = '0';
      _cantidadRetornadaController.text = '0';
      _costoUnitarioController.text = '0';
    }

    _initialDataLoaded = true;
  }

  String _formatNumberForInput(num value) {
    if (value % 1 == 0) {
      return value.toInt().toString();
    }

    return value.toString();
  }

  Future<void> _save({
    required EventModel event,
    required EventInventoryItemModel? currentItem,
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

    final num cantidadPlanificada = AppFormatters.parseDecimal(
      _cantidadPlanificadaController.text,
    );
    final num cantidadCargada = AppFormatters.parseDecimal(
      _cantidadCargadaController.text,
    );
    final num cantidadRetornada = AppFormatters.parseDecimal(
      _cantidadRetornadaController.text,
    );

    if (cantidadCargada > cantidadPlanificada) {
      _showMessage('La cantidad cargada no puede superar la planificada.');
      return;
    }

    if (cantidadRetornada > cantidadCargada) {
      _showMessage('La cantidad retornada no puede superar la cargada.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final bool isNew = currentItem == null;

    final EventInventoryItemModel item = EventInventoryItemModel(
      id: currentItem?.id ?? '',
      eventId: widget.eventId,
      categoria: _categoria,
      nombre: _nombreController.text.trim(),
      unidad: _unidadController.text.trim(),
      cantidadPlanificada: cantidadPlanificada,
      cantidadCargada: cantidadCargada,
      cantidadRetornada: cantidadRetornada,
      estado: _estado,
      observaciones: _observacionesController.text.trim(),
      costoUnitario: AppFormatters.parseDecimal(_costoUnitarioController.text),
      creadoPor: currentItem?.creadoPor ?? currentUser.uid,
      actualizadoPor: currentUser.uid,
      fechaCreacion: currentItem?.fechaCreacion,
      fechaActualizacion: null,
    );

    try {
      if (isNew) {
        await ref
            .read(eventInventoryRepositoryProvider)
            .createInventoryItem(item: item);
      } else {
        await ref
            .read(eventInventoryRepositoryProvider)
            .updateInventoryItem(item: item);
      }

      if (!mounted) {
        return;
      }

      _showMessage(
        isNew
            ? 'Ítem de inventario creado correctamente.'
            : 'Ítem de inventario actualizado correctamente.',
      );

      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/${event.id}');
      }
    } catch (error) {
      _showMessage('No se pudo guardar inventario: $error');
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

  String? _requiredNonNegativeNumber(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Campo obligatorio.';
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

    final AsyncValue<EventInventoryItemModel?> itemState = widget.isEditing
        ? ref.watch(
            inventoryItemByIdProvider('${widget.eventId}|${widget.itemId}'),
          )
        : const AsyncValue<EventInventoryItemModel?>.data(null);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Editar inventario' : 'Agregar inventario',
        ),
      ),
      body: SafeArea(
        child: eventState.when(
          data: (EventModel? event) {
            if (event == null) {
              return const Center(child: Text('El evento no existe.'));
            }

            return itemState.when(
              data: (EventInventoryItemModel? currentItem) {
                _loadInitialData(currentItem);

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
                              Text('Invitados: ${event.numeroInvitados}'),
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
                                initialValue: _categoria,
                                decoration: const InputDecoration(
                                  labelText: 'Categoría',
                                  prefixIcon: Icon(Icons.category_outlined),
                                ),
                                items: _categorias.map((String categoria) {
                                  return DropdownMenuItem<String>(
                                    value: categoria,
                                    child: Text(
                                      AppFormatters.labelFromKey(categoria),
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
                                          _categoria = value;
                                        });
                                      },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _nombreController,
                                validator: _requiredText,
                                enabled: !_isSaving,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Nombre del ítem',
                                  hintText: 'Ejemplo: platos tendidos blancos',
                                  prefixIcon: Icon(Icons.inventory_2_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _unidadController,
                                enabled: !_isSaving,
                                decoration: const InputDecoration(
                                  labelText: 'Unidad',
                                  hintText: 'Ejemplo: unidades, cajas, kg',
                                  prefixIcon: Icon(Icons.straighten),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _cantidadPlanificadaController,
                                validator: _requiredNonNegativeNumber,
                                enabled: !_isSaving,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: <TextInputFormatter>[
                                  DecimalTextInputFormatter(decimalDigits: 2),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Cantidad planificada',
                                  prefixIcon: Icon(Icons.playlist_add_check),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _cantidadCargadaController,
                                validator: _requiredNonNegativeNumber,
                                enabled: !_isSaving,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: <TextInputFormatter>[
                                  DecimalTextInputFormatter(decimalDigits: 2),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Cantidad cargada',
                                  prefixIcon: Icon(
                                    Icons.local_shipping_outlined,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _cantidadRetornadaController,
                                validator: _requiredNonNegativeNumber,
                                enabled: !_isSaving,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: <TextInputFormatter>[
                                  DecimalTextInputFormatter(decimalDigits: 2),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Cantidad retornada',
                                  prefixIcon: Icon(Icons.assignment_return),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _costoUnitarioController,
                                validator: _optionalNonNegativeNumber,
                                enabled: !_isSaving,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: <TextInputFormatter>[
                                  DecimalTextInputFormatter(decimalDigits: 2),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Costo unitario referencial',
                                  hintText: 'Opcional',
                                  prefixText: 'S/ ',
                                  prefixIcon: Icon(Icons.payments_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                key: ValueKey<String>(_estado),
                                initialValue: _estado,
                                decoration: const InputDecoration(
                                  labelText: 'Estado del ítem',
                                  prefixIcon: Icon(Icons.flag_outlined),
                                ),
                                items: AppInventoryStatus.values.map((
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
                                _save(event: event, currentItem: currentItem);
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
                          _isSaving ? 'Guardando...' : 'Guardar inventario',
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
                return Center(child: Text('No se pudo cargar el ítem: $error'));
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
