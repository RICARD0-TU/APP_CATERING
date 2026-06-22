import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/utils/app_navigation.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/menu_planning/data/models/master_supply_model.dart';
import 'package:catering_app/features/menu_planning/presentation/providers/menu_planning_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SupplyFormPage extends ConsumerStatefulWidget {
  const SupplyFormPage({this.supplyId, super.key});

  final String? supplyId;

  bool get isEditing {
    final String? id = supplyId;
    return id != null && id.trim().isNotEmpty;
  }

  @override
  ConsumerState<SupplyFormPage> createState() => _SupplyFormPageState();
}

class _SupplyFormPageState extends ConsumerState<SupplyFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _codigoController = TextEditingController();
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _categoriaController = TextEditingController();
  final TextEditingController _costoController = TextEditingController();
  final TextEditingController _diasController = TextEditingController();
  final TextEditingController _proveedorController = TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  String _tipoInsumo = AppSupplyType.perecible;
  String _unidadCompra = AppMeasureUnit.kilogramo;
  bool _requiereFrio = false;
  bool _activo = true;
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    _codigoController.dispose();
    _nombreController.dispose();
    _categoriaController.dispose();
    _costoController.dispose();
    _diasController.dispose();
    _proveedorController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  void _load(MasterSupplyModel? supply) {
    if (_loaded) {
      return;
    }

    if (supply != null) {
      _codigoController.text = supply.codigo;
      _nombreController.text = supply.nombre;
      _categoriaController.text = supply.categoria;
      _costoController.text = _format(supply.costoReferencial);
      _diasController.text = supply.diasCompraAntesEvento.toString();
      _proveedorController.text = supply.proveedorNombreSnapshot;
      _observacionesController.text = supply.observaciones;
      _requiereFrio = supply.requiereFrio;
      _activo = supply.activo;

      if (AppSupplyType.values.contains(supply.tipoInsumo)) {
        _tipoInsumo = supply.tipoInsumo;
      }

      if (AppMeasureUnit.values.contains(supply.unidadCompra)) {
        _unidadCompra = supply.unidadCompra;
      }
    } else {
      _diasController.text = '1';
    }

    _loaded = true;
  }

  String _format(num value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
  }

  Future<void> _save(MasterSupplyModel? current) async {
    final FormState? form = _formKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    final User? user = ref.read(authRepositoryProvider).currentUser;

    if (user == null) {
      _message('No se encontró una sesión activa.');
      return;
    }

    setState(() {
      _saving = true;
    });

    final MasterSupplyModel supply = MasterSupplyModel(
      id: current?.id ?? '',
      codigo: _codigoController.text.trim(),
      nombre: _nombreController.text.trim(),
      categoria: _categoriaController.text.trim(),
      tipoInsumo: _tipoInsumo,
      imagenUrl: current?.imagenUrl ?? '',
      unidadCompra: _unidadCompra,
      costoReferencial: AppFormatters.parseDecimal(_costoController.text),
      requiereFrio: _requiereFrio,
      diasCompraAntesEvento: int.tryParse(_diasController.text.trim()) ?? 1,
      proveedorSugeridoId: current?.proveedorSugeridoId ?? '',
      proveedorNombreSnapshot: _proveedorController.text.trim(),
      activo: _activo,
      observaciones: _observacionesController.text.trim(),
      creadoPor: current?.creadoPor ?? user.uid,
      actualizadoPor: user.uid,
      fechaCreacion: current?.fechaCreacion,
      fechaActualizacion: null,
    );

    try {
      await ref.read(menuPlanningRepositoryProvider).saveSupply(supply);

      if (!mounted) {
        return;
      }

      _message('Insumo guardado correctamente.');
      context.go(AppRoutes.menuPlanning);
    } catch (error) {
      _message('No se pudo guardar el insumo: $error');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  String? _required(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return 'Campo obligatorio.';
    }

    return null;
  }

  String? _money(String? value) {
    final String text = (value ?? '').trim();

    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }

    final num amount = AppFormatters.parseDecimal(text);

    if (amount <= 0) {
      return 'Ingresa un costo mayor a cero.';
    }

    return null;
  }

  String? _days(String? value) {
    final int? days = int.tryParse((value ?? '').trim());

    if (days == null || days < 0 || days > 15) {
      return 'Ingresa días entre 0 y 15.';
    }

    return null;
  }

  void _message(String text) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<MasterSupplyModel?> state = widget.isEditing
        ? ref.watch(supplyByIdProvider(widget.supplyId ?? ''))
        : const AsyncValue<MasterSupplyModel?>.data(null);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            AppNavigation.backOrGo(context, AppRoutes.menuPlanning);
          },
        ),
        title: Text(widget.isEditing ? 'Editar insumo' : 'Nuevo insumo'),
      ),
      body: SafeArea(
        child: state.when(
          data: (MasterSupplyModel? current) {
            _load(current);

            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: <Widget>[
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: <Widget>[
                          TextFormField(
                            controller: _codigoController,
                            validator: _required,
                            enabled: !_saving,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Código',
                              hintText: 'Ejemplo: INS-001',
                              prefixIcon: Icon(Icons.tag),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _nombreController,
                            validator: _required,
                            enabled: !_saving,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Nombre del insumo',
                              hintText: 'Ejemplo: Pollo',
                              prefixIcon: Icon(Icons.inventory_2_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _categoriaController,
                            validator: _required,
                            enabled: !_saving,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Categoría',
                              hintText: 'Ejemplo: Carnes, Verduras, Bebidas',
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _tipoInsumo,
                            decoration: const InputDecoration(
                              labelText: 'Tipo de insumo',
                              prefixIcon: Icon(Icons.kitchen_outlined),
                            ),
                            items: AppSupplyType.values.map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(AppFormatters.labelFromKey(value)),
                              );
                            }).toList(),
                            onChanged: _saving
                                ? null
                                : (String? value) {
                                    if (value == null) {
                                      return;
                                    }

                                    setState(() {
                                      _tipoInsumo = value;
                                      _requiereFrio =
                                          value == AppSupplyType.perecible;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _unidadCompra,
                            decoration: const InputDecoration(
                              labelText: 'Unidad de medida',
                              prefixIcon: Icon(Icons.scale_outlined),
                            ),
                            items: AppMeasureUnit.values.map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(AppFormatters.labelFromKey(value)),
                              );
                            }).toList(),
                            onChanged: _saving
                                ? null
                                : (String? value) {
                                    if (value == null) {
                                      return;
                                    }

                                    setState(() {
                                      _unidadCompra = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _costoController,
                            validator: _money,
                            enabled: !_saving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: <TextInputFormatter>[
                              DecimalTextInputFormatter(),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Costo referencial unitario',
                              prefixText: 'S/ ',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _diasController,
                            validator: _days,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Días de compra antes del evento',
                              hintText: 'Ejemplo: 1',
                              prefixIcon: Icon(Icons.calendar_today_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _proveedorController,
                            enabled: !_saving,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Proveedor o lugar sugerido',
                              hintText: 'Ejemplo: Mercado local',
                              prefixIcon: Icon(Icons.store_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _observacionesController,
                            enabled: !_saving,
                            minLines: 2,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Observaciones',
                              prefixIcon: Icon(Icons.notes_outlined),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Requiere frío'),
                            subtitle: const Text(
                              'Útil para alimentos perecibles como carnes, lácteos o salsas.',
                            ),
                            value: _requiereFrio,
                            onChanged: _saving
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _requiereFrio = value;
                                    });
                                  },
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Insumo activo'),
                            subtitle: const Text(
                              'Disponible para recetas y requerimientos de compra.',
                            ),
                            value: _activo,
                            onChanged: _saving
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _activo = value;
                                    });
                                  },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _saving ? null : () => _save(current),
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Guardando...' : 'Guardar insumo'),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object error, StackTrace stackTrace) {
            return Center(child: Text('No se pudo cargar el insumo: $error'));
          },
        ),
      ),
    );
  }
}
