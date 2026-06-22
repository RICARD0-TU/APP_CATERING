import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/utils/app_navigation.dart';
import 'package:catering_app/features/menu_planning/data/models/master_supply_model.dart';
import 'package:catering_app/features/menu_planning/data/models/menu_model.dart';
import 'package:catering_app/features/menu_planning/data/models/recipe_model.dart';
import 'package:catering_app/features/menu_planning/presentation/providers/menu_planning_providers.dart';
import 'package:catering_app/features/purchase_requirements/data/models/event_menu_model.dart';
import 'package:catering_app/features/purchase_requirements/data/models/event_purchase_requirement_model.dart';
import 'package:catering_app/features/purchase_requirements/data/models/purchase_event_info_model.dart';
import 'package:catering_app/features/purchase_requirements/presentation/providers/event_purchase_requirements_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventMenuRequirementsPage extends ConsumerStatefulWidget {
  const EventMenuRequirementsPage({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<EventMenuRequirementsPage> createState() =>
      _EventMenuRequirementsPageState();
}

class _EventMenuRequirementsPageState
    extends ConsumerState<EventMenuRequirementsPage> {
  final TextEditingController _guestsController = TextEditingController();
  final TextEditingController _marginController = TextEditingController();

  String _selectedMenuId = '';
  bool _generating = false;
  bool _eventInfoLoaded = false;

  @override
  void initState() {
    super.initState();
    _guestsController.text = '50';
    _marginController.text = '10';
  }

  @override
  void dispose() {
    _guestsController.dispose();
    _marginController.dispose();
    super.dispose();
  }

  void _applyEventInfo(PurchaseEventInfoModel? eventInfo) {
    if (_eventInfoLoaded || eventInfo == null) {
      return;
    }

    if (eventInfo.numeroInvitados > 0) {
      _guestsController.text = eventInfo.numeroInvitados.toString();
    }

    _eventInfoLoaded = true;
  }

  MenuModel? _findMenu(List<MenuModel> menus, String id) {
    for (final MenuModel menu in menus) {
      if (menu.id == id) {
        return menu;
      }
    }

    return null;
  }

  Future<void> _generate({
    required PurchaseEventInfoModel eventInfo,
    required List<MenuModel> menus,
    required List<RecipeModel> recipes,
    required List<MasterSupplyModel> supplies,
  }) async {
    final MenuModel? menu = _findMenu(menus, _selectedMenuId);
    final int guests = int.tryParse(_guestsController.text.trim()) ?? 0;
    final num margin = AppFormatters.parseDecimal(_marginController.text);

    if (eventInfo.fechaEvento == null) {
      _message('El evento no tiene fecha registrada.');
      return;
    }

    if (menu == null) {
      _message('Selecciona un menú.');
      return;
    }

    if (guests <= 0) {
      _message('Ingresa una cantidad de invitados válida.');
      return;
    }

    if (margin < 0 || margin > 50) {
      _message('El margen debe estar entre 0% y 50%.');
      return;
    }

    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _message('No se encontró una sesión activa.');
      return;
    }

    setState(() {
      _generating = true;
    });

    try {
      await ref
          .read(eventPurchaseRequirementsRepositoryProvider)
          .generateRequirements(
            eventId: widget.eventId,
            menu: menu,
            recipes: recipes,
            supplies: supplies,
            invitados: guests,
            margenSeguridad: margin,
            fechaEvento: eventInfo.fechaEvento!,
            userId: user.uid,
          );

      if (!mounted) {
        return;
      }

      _message('Lista de compras generada correctamente.');
    } catch (error) {
      _message('No se pudo generar la lista de compras: $error');
    } finally {
      if (mounted) {
        setState(() {
          _generating = false;
        });
      }
    }
  }

  Future<void> _changeStatus(
    EventPurchaseRequirementModel requirement,
    String status,
  ) async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _message('No se encontró una sesión activa.');
      return;
    }

    try {
      await ref
          .read(eventPurchaseRequirementsRepositoryProvider)
          .updateRequirementStatus(
            eventId: widget.eventId,
            requirementId: requirement.id,
            status: status,
            userId: user.uid,
          );
    } catch (error) {
      _message('No se pudo actualizar el estado: $error');
    }
  }

  Future<void> _editRequirement(
    EventPurchaseRequirementModel requirement,
  ) async {
    final TextEditingController quantityController = TextEditingController(
      text: _format(requirement.cantidadAComprar),
    );
    final TextEditingController costController = TextEditingController(
      text: _format(requirement.costoUnitarioReferencial),
    );
    final TextEditingController observationController = TextEditingController(
      text: requirement.observaciones,
    );

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('Editar ${requirement.nombre}'),
          content: SingleChildScrollView(
            child: Column(
              children: <Widget>[
                TextField(
                  controller: quantityController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: <TextInputFormatter>[
                    DecimalTextInputFormatter(decimalDigits: 3),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Cantidad a comprar',
                    suffixText: AppFormatters.labelFromKey(requirement.unidad),
                    prefixIcon: const Icon(Icons.scale_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: costController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: <TextInputFormatter>[
                    DecimalTextInputFormatter(),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Costo unitario',
                    prefixText: 'S/ ',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: observationController,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Observaciones',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    if (saved != true) {
      quantityController.dispose();
      costController.dispose();
      observationController.dispose();
      return;
    }

    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _message('No se encontró una sesión activa.');
      return;
    }

    try {
      await ref
          .read(eventPurchaseRequirementsRepositoryProvider)
          .updateRequirementDetails(
            eventId: widget.eventId,
            requirementId: requirement.id,
            quantity: AppFormatters.parseDecimal(quantityController.text),
            unitCost: AppFormatters.parseDecimal(costController.text),
            observations: observationController.text.trim(),
            userId: user.uid,
          );

      _message('Requerimiento actualizado.');
    } catch (error) {
      _message('No se pudo actualizar el requerimiento: $error');
    } finally {
      quantityController.dispose();
      costController.dispose();
      observationController.dispose();
    }
  }

  String _format(num value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(3);
  }

  void _message(String text) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _date(DateTime? value) {
    if (value == null) {
      return 'Sin fecha';
    }

    return '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/'
        '${value.year}';
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PurchaseEventInfoModel?> eventInfoState = ref.watch(
      purchaseEventInfoProvider(widget.eventId),
    );
    final AsyncValue<List<MenuModel>> menusState = ref.watch(
      menusStreamProvider,
    );
    final AsyncValue<List<RecipeModel>> recipesState = ref.watch(
      recipesStreamProvider,
    );
    final AsyncValue<List<MasterSupplyModel>> suppliesState = ref.watch(
      suppliesStreamProvider,
    );
    final AsyncValue<EventMenuModel?> eventMenuState = ref.watch(
      eventMenuProvider(widget.eventId),
    );
    final AsyncValue<List<EventPurchaseRequirementModel>> requirementsState =
        ref.watch(eventPurchaseRequirementsProvider(widget.eventId));

    return AppBackScope(
      fallbackRoute: '/events/${widget.eventId}',
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Volver',
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              AppNavigation.backOrGo(context, '/events/${widget.eventId}');
            },
          ),
          title: const Text('Menú y compras'),
        ),
        body: SafeArea(
          child: eventInfoState.when(
            data: (PurchaseEventInfoModel? eventInfo) {
              _applyEventInfo(eventInfo);

              if (eventInfo == null) {
                return const Center(
                  child: Text('No se encontró información del evento.'),
                );
              }

              return menusState.when(
                data: (List<MenuModel> menus) {
                  return recipesState.when(
                    data: (List<RecipeModel> recipes) {
                      return suppliesState.when(
                        data: (List<MasterSupplyModel> supplies) {
                          final List<MenuModel> activeMenus = menus
                              .where((MenuModel menu) => menu.activo)
                              .toList();

                          final Set<String> activeMenuIds = activeMenus
                              .map((MenuModel menu) => menu.id)
                              .toSet();

                          final String selectedMenuValue =
                              activeMenuIds.contains(_selectedMenuId)
                              ? _selectedMenuId
                              : '';

                          return ListView(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                            children: <Widget>[
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text(
                                        'Generar requerimiento de compras',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        eventInfo.clienteNombre.isEmpty
                                            ? 'Evento seleccionado'
                                            : eventInfo.clienteNombre,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      DropdownButtonFormField<String>(
                                        initialValue: selectedMenuValue,
                                        decoration: const InputDecoration(
                                          labelText: 'Menú del evento',
                                          prefixIcon: Icon(
                                            Icons.restaurant_menu,
                                          ),
                                        ),
                                        items: <DropdownMenuItem<String>>[
                                          const DropdownMenuItem<String>(
                                            value: '',
                                            child: Text('Seleccionar menú'),
                                          ),
                                          ...activeMenus.map((MenuModel menu) {
                                            return DropdownMenuItem<String>(
                                              value: menu.id,
                                              child: Text(menu.nombre),
                                            );
                                          }),
                                        ],
                                        onChanged: _generating
                                            ? null
                                            : (String? value) {
                                                final MenuModel? menu =
                                                    _findMenu(
                                                      activeMenus,
                                                      value ?? '',
                                                    );

                                                setState(() {
                                                  _selectedMenuId = value ?? '';

                                                  if (menu != null) {
                                                    _marginController.text =
                                                        menu.margenSugerido
                                                            .toString();
                                                  }
                                                });
                                              },
                                      ),
                                      const SizedBox(height: 12),
                                      TextField(
                                        controller: _guestsController,
                                        enabled: !_generating,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: <TextInputFormatter>[
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        decoration: const InputDecoration(
                                          labelText: 'Número de invitados',
                                          prefixIcon: Icon(
                                            Icons.people_outline,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      TextField(
                                        controller: _marginController,
                                        enabled: !_generating,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        inputFormatters: <TextInputFormatter>[
                                          DecimalTextInputFormatter(),
                                        ],
                                        decoration: const InputDecoration(
                                          labelText: 'Margen de seguridad',
                                          suffixText: '%',
                                          prefixIcon: Icon(Icons.percent),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: const Icon(
                                          Icons.calendar_today_outlined,
                                        ),
                                        title: const Text('Fecha del evento'),
                                        subtitle: Text(
                                          _date(eventInfo.fechaEvento),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      FilledButton.icon(
                                        onPressed: _generating
                                            ? null
                                            : () => _generate(
                                                eventInfo: eventInfo,
                                                menus: activeMenus,
                                                recipes: recipes,
                                                supplies: supplies,
                                              ),
                                        icon: _generating
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                            : const Icon(
                                                Icons.playlist_add_check,
                                              ),
                                        label: Text(
                                          _generating
                                              ? 'Generando...'
                                              : 'Generar lista de compras',
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      OutlinedButton.icon(
                                        onPressed: () {
                                          context.push('/events//purchases');
                                        },
                                        icon: const Icon(
                                          Icons.shopping_bag_outlined,
                                        ),
                                        label: const Text(
                                          'Ir a compras reales',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              eventMenuState.when(
                                data: (EventMenuModel? eventMenu) {
                                  if (eventMenu == null) {
                                    return const SizedBox.shrink();
                                  }

                                  return Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(18),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          const Text(
                                            'Menú seleccionado',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(eventMenu.menuNombreSnapshot),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: <Widget>[
                                              Chip(
                                                label: Text(
                                                  '${eventMenu.invitados} invitados',
                                                ),
                                              ),
                                              Chip(
                                                label: Text(
                                                  'Margen ${eventMenu.margenSeguridad}%',
                                                ),
                                              ),
                                              Chip(
                                                label: Text(
                                                  'Venta ${AppFormatters.currency(eventMenu.ventaEstimada)}',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                                loading: () => const SizedBox.shrink(),
                                error: (Object error, StackTrace stackTrace) {
                                  return Text(
                                    'No se pudo cargar el menú: $error',
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              requirementsState.when(
                                data:
                                    (
                                      List<EventPurchaseRequirementModel>
                                      requirements,
                                    ) {
                                      final num total = requirements
                                          .fold<num>(0, (
                                            num sum,
                                            EventPurchaseRequirementModel
                                            requirement,
                                          ) {
                                            if (requirement.estado ==
                                                AppPurchaseRequirementStatus
                                                    .cancelado) {
                                              return sum;
                                            }

                                            return sum +
                                                requirement.costoEstimado;
                                          });

                                      return Card(
                                        child: Padding(
                                          padding: const EdgeInsets.all(18),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Row(
                                                children: <Widget>[
                                                  const Expanded(
                                                    child: Text(
                                                      'Lista de compras',
                                                      style: TextStyle(
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    AppFormatters.currency(
                                                      total,
                                                    ),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 12),
                                              if (requirements.isEmpty)
                                                const Text(
                                                  'Todavía no se generó una lista de compras.',
                                                )
                                              else
                                                ...requirements.map((
                                                  EventPurchaseRequirementModel
                                                  item,
                                                ) {
                                                  return _RequirementTile(
                                                    requirement: item,
                                                    onEdit: () {
                                                      _editRequirement(item);
                                                    },
                                                    onStatusChanged:
                                                        (String value) {
                                                          _changeStatus(
                                                            item,
                                                            value,
                                                          );
                                                        },
                                                  );
                                                }),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                loading: () {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                },
                                error: (Object error, StackTrace stackTrace) {
                                  return Text(
                                    'No se pudo cargar la lista de compras: $error',
                                  );
                                },
                              ),
                            ],
                          );
                        },
                        loading: () {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        },
                        error: (Object error, StackTrace stackTrace) {
                          return Center(
                            child: Text(
                              'No se pudieron cargar insumos: $error',
                            ),
                          );
                        },
                      );
                    },
                    loading: () {
                      return const Center(child: CircularProgressIndicator());
                    },
                    error: (Object error, StackTrace stackTrace) {
                      return Center(
                        child: Text('No se pudieron cargar recetas: $error'),
                      );
                    },
                  );
                },
                loading: () {
                  return const Center(child: CircularProgressIndicator());
                },
                error: (Object error, StackTrace stackTrace) {
                  return Center(
                    child: Text('No se pudieron cargar menús: $error'),
                  );
                },
              );
            },
            loading: () {
              return const Center(child: CircularProgressIndicator());
            },
            error: (Object error, StackTrace stackTrace) {
              return Center(child: Text('No se pudo cargar el evento: $error'));
            },
          ),
        ),
      ),
    );
  }
}

class _RequirementTile extends StatelessWidget {
  const _RequirementTile({
    required this.requirement,
    required this.onEdit,
    required this.onStatusChanged,
  });

  final EventPurchaseRequirementModel requirement;
  final VoidCallback onEdit;
  final ValueChanged<String> onStatusChanged;

  String _date(DateTime? value) {
    if (value == null) {
      return '-';
    }

    return '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/'
        '${value.year}';
  }

  @override
  Widget build(BuildContext context) {
    final bool cancelled =
        requirement.estado == AppPurchaseRequirementStatus.cancelado;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  requirement.nombre,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    decoration: cancelled ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                AppFormatters.currency(requirement.costoEstimado),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              IconButton(
                tooltip: 'Editar',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Cantidad a comprar: '
            '${AppFormatters.quantity(requirement.cantidadAComprar, requirement.unidad)}',
          ),
          Text(
            'Calculado: '
            '${AppFormatters.quantity(requirement.cantidadCalculada, requirement.unidad)} '
            '+ margen ${requirement.margenSeguridad}%',
          ),
          Text(
            'Costo unitario: '
            '${AppFormatters.currency(requirement.costoUnitarioReferencial)}',
          ),
          Text('Compra sugerida: ${_date(requirement.fechaSugeridaCompra)}'),
          if (requirement.observaciones.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text('Observación: ${requirement.observaciones}'),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              Chip(
                label: Text(AppFormatters.labelFromKey(requirement.tipoInsumo)),
              ),
              if (requirement.requiereFrio)
                const Chip(label: Text('Requiere frío')),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue:
                AppPurchaseRequirementStatus.values.contains(requirement.estado)
                ? requirement.estado
                : AppPurchaseRequirementStatus.pendienteCompra,
            decoration: const InputDecoration(
              labelText: 'Estado',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            items: AppPurchaseRequirementStatus.values.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(AppFormatters.labelFromKey(value)),
              );
            }).toList(),
            onChanged: (String? value) {
              if (value == null) {
                return;
              }

              onStatusChanged(value);
            },
          ),
        ],
      ),
    );
  }
}
