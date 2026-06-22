import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/utils/app_navigation.dart';
import 'package:catering_app/features/purchase_requirements/data/models/event_purchase_requirement_model.dart';
import 'package:catering_app/features/purchase_requirements/presentation/providers/event_purchase_requirements_providers.dart';
import 'package:catering_app/features/purchases/data/models/event_purchase_model.dart';
import 'package:catering_app/features/purchases/presentation/providers/event_purchases_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventPurchaseFormPage extends ConsumerStatefulWidget {
  const EventPurchaseFormPage({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<EventPurchaseFormPage> createState() =>
      _EventPurchaseFormPageState();
}

class _EventPurchaseFormPageState extends ConsumerState<EventPurchaseFormPage> {
  final TextEditingController _providerController = TextEditingController();
  final TextEditingController _observationsController = TextEditingController();

  final Map<String, TextEditingController> _quantityControllers =
      <String, TextEditingController>{};
  final Map<String, TextEditingController> _costControllers =
      <String, TextEditingController>{};
  final Map<String, TextEditingController> _itemObservationControllers =
      <String, TextEditingController>{};
  final Map<String, String> _receptionStatusByRequirement = <String, String>{};

  DateTime _purchaseDate = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _providerController.dispose();
    _observationsController.dispose();

    for (final TextEditingController controller
        in _quantityControllers.values) {
      controller.dispose();
    }

    for (final TextEditingController controller in _costControllers.values) {
      controller.dispose();
    }

    for (final TextEditingController controller
        in _itemObservationControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  void _prepareControllers(List<EventPurchaseRequirementModel> requirements) {
    for (final EventPurchaseRequirementModel item in requirements) {
      if (_quantityControllers.containsKey(item.id)) {
        continue;
      }

      _quantityControllers[item.id] = TextEditingController(
        text: _format(item.cantidadAComprar),
      );
      _costControllers[item.id] = TextEditingController(
        text: _format(item.costoUnitarioReferencial),
      );
      _itemObservationControllers[item.id] = TextEditingController(
        text: item.observaciones,
      );
      _receptionStatusByRequirement[item.id] =
          AppPurchaseReceptionStatus.conforme;
    }
  }

  String _format(num value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(3);
  }

  Future<void> _pickDate() async {
    final DateTime? result = await showDatePicker(
      context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (result == null) {
      return;
    }

    setState(() {
      _purchaseDate = result;
    });
  }

  String _date(DateTime value) {
    return '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/'
        '${value.year}';
  }

  Future<void> _save(List<EventPurchaseRequirementModel> requirements) async {
    final String provider = _providerController.text.trim();

    if (provider.isEmpty) {
      _message('Ingresa el proveedor o lugar de compra.');
      return;
    }

    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _message('No se encontró una sesión activa.');
      return;
    }

    final List<EventPurchaseItemModel> items = <EventPurchaseItemModel>[];
    num totalEstimated = 0;
    num totalReal = 0;

    for (final EventPurchaseRequirementModel requirement in requirements) {
      if (requirement.estado == AppPurchaseRequirementStatus.cancelado) {
        continue;
      }

      final num quantity = AppFormatters.parseDecimal(
        _quantityControllers[requirement.id]?.text ?? '',
      );
      final num unitCost = AppFormatters.parseDecimal(
        _costControllers[requirement.id]?.text ?? '',
      );

      if (quantity <= 0 || unitCost <= 0) {
        _message('Revisa cantidad y costo de ${requirement.nombre}.');
        return;
      }

      final num subtotal = quantity * unitCost;
      totalEstimated += requirement.costoEstimado;
      totalReal += subtotal;

      items.add(
        EventPurchaseItemModel(
          requirementId: requirement.id,
          supplyId: requirement.supplyId,
          nombre: requirement.nombre,
          tipoInsumo: requirement.tipoInsumo,
          unidad: requirement.unidad,
          cantidadRequerida: requirement.cantidadAComprar,
          cantidadComprada: quantity,
          costoUnitarioReal: unitCost,
          subtotalReal: subtotal,
          estadoRecepcion:
              _receptionStatusByRequirement[requirement.id] ??
              AppPurchaseReceptionStatus.conforme,
          observaciones:
              _itemObservationControllers[requirement.id]?.text.trim() ?? '',
        ),
      );
    }

    if (items.isEmpty) {
      _message('No hay insumos disponibles para registrar.');
      return;
    }

    setState(() {
      _saving = true;
    });

    final EventPurchaseModel purchase = EventPurchaseModel(
      id: '',
      eventId: widget.eventId,
      proveedorNombre: provider,
      fechaCompra: _purchaseDate,
      estado: AppEventPurchaseStatus.recibido,
      totalEstimado: totalEstimated,
      totalReal: totalReal,
      items: items,
      observaciones: _observationsController.text.trim(),
      creadoPor: user.uid,
      actualizadoPor: user.uid,
      fechaCreacion: null,
      fechaActualizacion: null,
    );

    try {
      await ref
          .read(eventPurchasesRepositoryProvider)
          .createPurchase(purchase: purchase, userId: user.uid);

      if (!mounted) {
        return;
      }

      _message('Compra registrada correctamente.');
      context.go('/events/${widget.eventId}/purchases');
    } catch (error) {
      _message('No se pudo registrar la compra: $error');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _message(String text) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final requirementsState = ref.watch(
      eventPurchaseRequirementsProvider(widget.eventId),
    );

    return AppBackScope(
      fallbackRoute: '/events/${widget.eventId}/purchases',
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Volver',
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              AppNavigation.backOrGo(
                context,
                '/events/${widget.eventId}/purchases',
              );
            },
          ),
          title: const Text('Registrar compra'),
        ),
        body: SafeArea(
          child: requirementsState.when(
            data: (List<EventPurchaseRequirementModel> requirements) {
              final List<EventPurchaseRequirementModel> availableRequirements =
                  requirements
                      .where(
                        (EventPurchaseRequirementModel item) =>
                            item.estado !=
                            AppPurchaseRequirementStatus.cancelado,
                      )
                      .toList();

              _prepareControllers(availableRequirements);

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: <Widget>[
                          TextField(
                            controller: _providerController,
                            enabled: !_saving,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Proveedor o lugar de compra',
                              hintText: 'Ejemplo: Mercado local',
                              prefixIcon: Icon(Icons.store_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.calendar_today_outlined),
                            title: const Text('Fecha de compra'),
                            subtitle: Text(_date(_purchaseDate)),
                            trailing: TextButton(
                              onPressed: _saving ? null : _pickDate,
                              child: const Text('Cambiar'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _observationsController,
                            enabled: !_saving,
                            minLines: 2,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Observaciones generales',
                              prefixIcon: Icon(Icons.notes_outlined),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Insumos recibidos',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  if (availableRequirements.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(22),
                        child: Text(
                          'Primero genera la lista de compras del evento.',
                        ),
                      ),
                    )
                  else
                    ...availableRequirements.map((
                      EventPurchaseRequirementModel requirement,
                    ) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                requirement.nombre,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Requerido: '
                                '${AppFormatters.quantity(requirement.cantidadAComprar, requirement.unidad)}',
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller:
                                    _quantityControllers[requirement.id],
                                enabled: !_saving,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: <TextInputFormatter>[
                                  DecimalTextInputFormatter(decimalDigits: 3),
                                ],
                                decoration: InputDecoration(
                                  labelText: 'Cantidad comprada',
                                  suffixText: AppFormatters.labelFromKey(
                                    requirement.unidad,
                                  ),
                                  prefixIcon: const Icon(Icons.scale_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _costControllers[requirement.id],
                                enabled: !_saving,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: <TextInputFormatter>[
                                  DecimalTextInputFormatter(),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Costo unitario real',
                                  prefixText: 'S/ ',
                                  prefixIcon: Icon(Icons.payments_outlined),
                                ),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                initialValue:
                                    _receptionStatusByRequirement[requirement
                                        .id],
                                decoration: const InputDecoration(
                                  labelText: 'Estado de recepción',
                                  prefixIcon: Icon(Icons.fact_check_outlined),
                                ),
                                items: AppPurchaseReceptionStatus.values.map((
                                  String value,
                                ) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(
                                      AppFormatters.labelFromKey(value),
                                    ),
                                  );
                                }).toList(),
                                onChanged: _saving
                                    ? null
                                    : (String? value) {
                                        if (value == null) {
                                          return;
                                        }

                                        setState(() {
                                          _receptionStatusByRequirement[requirement
                                                  .id] =
                                              value;
                                        });
                                      },
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller:
                                    _itemObservationControllers[requirement.id],
                                enabled: !_saving,
                                minLines: 1,
                                maxLines: 3,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Observación del insumo',
                                  prefixIcon: Icon(Icons.notes_outlined),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _saving
                        ? null
                        : () => _save(availableRequirements),
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _saving ? 'Guardando...' : 'Guardar compra real',
                    ),
                  ),
                ],
              );
            },
            loading: () {
              return const Center(child: CircularProgressIndicator());
            },
            error: (Object error, StackTrace stackTrace) {
              return Center(child: Text('No se pudo cargar la lista: $error'));
            },
          ),
        ),
      ),
    );
  }
}
