import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/utils/app_navigation.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/menu_planning/data/models/menu_model.dart';
import 'package:catering_app/features/menu_planning/presentation/providers/menu_planning_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MenuFormPage extends ConsumerStatefulWidget {
  const MenuFormPage({this.menuId, super.key});

  final String? menuId;

  bool get isEditing {
    final String? id = menuId;
    return id != null && id.trim().isNotEmpty;
  }

  @override
  ConsumerState<MenuFormPage> createState() => _MenuFormPageState();
}

class _MenuFormPageState extends ConsumerState<MenuFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _codigoController = TextEditingController();
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _precioController = TextEditingController();
  final TextEditingController _margenController = TextEditingController();

  String _tipoServicio = AppMenuType.buffet;
  bool _activo = true;
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    _codigoController.dispose();
    _nombreController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    _margenController.dispose();
    super.dispose();
  }

  void _load(MenuModel? menu) {
    if (_loaded) {
      return;
    }

    if (menu != null) {
      _codigoController.text = menu.codigo;
      _nombreController.text = menu.nombre;
      _descripcionController.text = menu.descripcion;
      _precioController.text = _format(menu.precioPorPersona);
      _margenController.text = _format(menu.margenSugerido);
      _activo = menu.activo;

      if (AppMenuType.values.contains(menu.tipoServicio)) {
        _tipoServicio = menu.tipoServicio;
      }
    } else {
      _margenController.text = '10';
    }

    _loaded = true;
  }

  String _format(num value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
  }

  Future<void> _save(MenuModel? current) async {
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

    final MenuModel menu = MenuModel(
      id: current?.id ?? '',
      codigo: _codigoController.text.trim(),
      nombre: _nombreController.text.trim(),
      tipoServicio: _tipoServicio,
      descripcion: _descripcionController.text.trim(),
      imagenUrl: current?.imagenUrl ?? '',
      precioPorPersona: AppFormatters.parseDecimal(_precioController.text),
      margenSugerido: AppFormatters.parseDecimal(_margenController.text),
      activo: _activo,
      creadoPor: current?.creadoPor ?? user.uid,
      actualizadoPor: user.uid,
      fechaCreacion: current?.fechaCreacion,
      fechaActualizacion: null,
    );

    try {
      await ref.read(menuPlanningRepositoryProvider).saveMenu(menu);

      if (!mounted) {
        return;
      }

      _message('Menú guardado correctamente.');
      context.go(AppRoutes.menuPlanning);
    } catch (error) {
      _message('No se pudo guardar el menú: $error');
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
      return 'Ingresa un monto mayor a cero.';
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
    final AsyncValue<MenuModel?> state = widget.isEditing
        ? ref.watch(menuByIdProvider(widget.menuId ?? ''))
        : const AsyncValue<MenuModel?>.data(null);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            AppNavigation.backOrGo(context, AppRoutes.menuPlanning);
          },
        ),
        title: Text(widget.isEditing ? 'Editar menú' : 'Nuevo menú'),
      ),
      body: SafeArea(
        child: state.when(
          data: (MenuModel? current) {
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
                              hintText: 'Ejemplo: MENU-001',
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
                              labelText: 'Nombre del menú',
                              hintText: 'Ejemplo: Buffet criollo',
                              prefixIcon: Icon(Icons.restaurant_menu),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _tipoServicio,
                            decoration: const InputDecoration(
                              labelText: 'Tipo de servicio',
                              prefixIcon: Icon(Icons.room_service_outlined),
                            ),
                            items: AppMenuType.values.map((String value) {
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
                                      _tipoServicio = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _descripcionController,
                            validator: _required,
                            enabled: !_saving,
                            minLines: 3,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Descripción',
                              hintText:
                                  'Describe qué incluye el servicio del menú.',
                              prefixIcon: Icon(Icons.description_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _precioController,
                            validator: _money,
                            enabled: !_saving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: <TextInputFormatter>[
                              DecimalTextInputFormatter(),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Precio de venta por persona',
                              prefixText: 'S/ ',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _margenController,
                            validator: _required,
                            enabled: !_saving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: <TextInputFormatter>[
                              DecimalTextInputFormatter(),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Margen de seguridad sugerido',
                              suffixText: '%',
                              prefixIcon: Icon(Icons.percent),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Menú activo'),
                            subtitle: const Text(
                              'Disponible para seleccionar en eventos.',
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
                    label: Text(_saving ? 'Guardando...' : 'Guardar menú'),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object error, StackTrace stackTrace) {
            return Center(child: Text('No se pudo cargar el menú: $error'));
          },
        ),
      ),
    );
  }
}
