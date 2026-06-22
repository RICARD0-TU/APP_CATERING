import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/utils/app_navigation.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/menu_planning/data/models/master_supply_model.dart';
import 'package:catering_app/features/menu_planning/data/models/menu_model.dart';
import 'package:catering_app/features/menu_planning/data/models/recipe_model.dart';
import 'package:catering_app/features/menu_planning/presentation/providers/menu_planning_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class RecipeFormPage extends ConsumerStatefulWidget {
  const RecipeFormPage({this.recipeId, super.key});

  final String? recipeId;

  bool get isEditing {
    final String? id = recipeId;
    return id != null && id.trim().isNotEmpty;
  }

  @override
  ConsumerState<RecipeFormPage> createState() => _RecipeFormPageState();
}

class _RecipeFormPageState extends ConsumerState<RecipeFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _porcionesController = TextEditingController();
  final TextEditingController _cantidadController = TextEditingController();

  String _menuId = '';
  String _selectedSupplyId = '';
  bool _activo = true;
  bool _saving = false;
  bool _loaded = false;

  final List<RecipeIngredientModel> _ingredients = <RecipeIngredientModel>[];

  @override
  void dispose() {
    _nombreController.dispose();
    _porcionesController.dispose();
    _cantidadController.dispose();
    super.dispose();
  }

  void _load(RecipeModel? recipe) {
    if (_loaded) {
      return;
    }

    if (recipe != null) {
      _menuId = recipe.menuId;
      _nombreController.text = recipe.nombre;
      _porcionesController.text = _format(recipe.porcionesBase);
      _activo = recipe.activo;
      _ingredients
        ..clear()
        ..addAll(recipe.ingredientes);
    } else {
      _porcionesController.text = '1';
    }

    _loaded = true;
  }

  String _format(num value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
  }

  MasterSupplyModel? _findSupply(List<MasterSupplyModel> supplies, String id) {
    for (final MasterSupplyModel supply in supplies) {
      if (supply.id == id) {
        return supply;
      }
    }

    return null;
  }

  void _addIngredient(List<MasterSupplyModel> supplies) {
    final MasterSupplyModel? supply = _findSupply(supplies, _selectedSupplyId);
    final num quantity = AppFormatters.parseDecimal(_cantidadController.text);

    if (supply == null) {
      _message('Selecciona un insumo.');
      return;
    }

    if (quantity <= 0) {
      _message('Ingresa una cantidad por persona mayor a cero.');
      return;
    }

    setState(() {
      _ingredients.add(
        RecipeIngredientModel(
          supplyId: supply.id,
          nombre: supply.nombre,
          tipoInsumo: supply.tipoInsumo,
          cantidadPorPorcion: quantity,
          unidad: supply.unidadCompra,
          costoReferencial: supply.costoReferencial,
        ),
      );

      _cantidadController.clear();
    });
  }

  Future<void> _save(RecipeModel? current) async {
    final FormState? form = _formKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    if (_menuId.trim().isEmpty) {
      _message('Selecciona el menú al que pertenece la receta.');
      return;
    }

    if (_ingredients.isEmpty) {
      _message('Agrega al menos un ingrediente.');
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

    final RecipeModel recipe = RecipeModel(
      id: current?.id ?? '',
      menuId: _menuId,
      nombre: _nombreController.text.trim(),
      imagenUrl: current?.imagenUrl ?? '',
      porcionesBase: AppFormatters.parseDecimal(_porcionesController.text),
      ingredientes: List<RecipeIngredientModel>.from(_ingredients),
      activo: _activo,
      creadoPor: current?.creadoPor ?? user.uid,
      actualizadoPor: user.uid,
      fechaCreacion: current?.fechaCreacion,
      fechaActualizacion: null,
    );

    try {
      await ref.read(menuPlanningRepositoryProvider).saveRecipe(recipe);

      if (!mounted) {
        return;
      }

      _message('Receta guardada correctamente.');
      context.go(AppRoutes.menuPlanning);
    } catch (error) {
      _message('No se pudo guardar la receta: $error');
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

  String? _positive(String? value) {
    final num amount = AppFormatters.parseDecimal(value ?? '');

    if (amount <= 0) {
      return 'Ingresa un valor mayor a cero.';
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
    final AsyncValue<RecipeModel?> recipeState = widget.isEditing
        ? ref.watch(recipeByIdProvider(widget.recipeId ?? ''))
        : const AsyncValue<RecipeModel?>.data(null);

    final AsyncValue<List<MenuModel>> menusState = ref.watch(
      menusStreamProvider,
    );

    final AsyncValue<List<MasterSupplyModel>> suppliesState = ref.watch(
      suppliesStreamProvider,
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            AppNavigation.backOrGo(context, AppRoutes.menuPlanning);
          },
        ),
        title: Text(widget.isEditing ? 'Editar receta' : 'Nueva receta'),
      ),
      body: SafeArea(
        child: recipeState.when(
          data: (RecipeModel? currentRecipe) {
            _load(currentRecipe);

            return menusState.when(
              data: (List<MenuModel> menus) {
                return suppliesState.when(
                  data: (List<MasterSupplyModel> supplies) {
                    final List<MenuModel> activeMenus = menus
                        .where((MenuModel menu) => menu.activo)
                        .toList();

                    final List<MasterSupplyModel> activeSupplies = supplies
                        .where((MasterSupplyModel supply) => supply.activo)
                        .toList();

                    final Set<String> menuIds = activeMenus
                        .map((MenuModel menu) => menu.id)
                        .toSet();

                    final Set<String> supplyIds = activeSupplies
                        .map((MasterSupplyModel supply) => supply.id)
                        .toSet();

                    final String menuValue = menuIds.contains(_menuId)
                        ? _menuId
                        : '';

                    final String supplyValue =
                        supplyIds.contains(_selectedSupplyId)
                        ? _selectedSupplyId
                        : '';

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
                                  DropdownButtonFormField<String>(
                                    initialValue: menuValue,
                                    validator: (String? value) {
                                      if ((value ?? '').isEmpty) {
                                        return 'Selecciona un menú.';
                                      }

                                      return null;
                                    },
                                    decoration: const InputDecoration(
                                      labelText: 'Menú asociado',
                                      prefixIcon: Icon(Icons.restaurant_menu),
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
                                    onChanged: _saving
                                        ? null
                                        : (String? value) {
                                            setState(() {
                                              _menuId = value ?? '';
                                            });
                                          },
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _nombreController,
                                    validator: _required,
                                    enabled: !_saving,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    decoration: const InputDecoration(
                                      labelText: 'Nombre de la receta',
                                      hintText: 'Ejemplo: Ají de gallina',
                                      prefixIcon: Icon(
                                        Icons.soup_kitchen_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _porcionesController,
                                    validator: _positive,
                                    enabled: !_saving,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    inputFormatters: <TextInputFormatter>[
                                      DecimalTextInputFormatter(),
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Porciones base',
                                      hintText: 'Normalmente 1',
                                      prefixIcon: Icon(Icons.people_outline),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('Receta activa'),
                                    subtitle: const Text(
                                      'Disponible para generar requerimientos de compra.',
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
                          const SizedBox(height: 16),
                          Card(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'Ingredientes por persona',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<String>(
                                    initialValue: supplyValue,
                                    decoration: const InputDecoration(
                                      labelText: 'Insumo',
                                      prefixIcon: Icon(
                                        Icons.inventory_2_outlined,
                                      ),
                                    ),
                                    items: <DropdownMenuItem<String>>[
                                      const DropdownMenuItem<String>(
                                        value: '',
                                        child: Text('Seleccionar insumo'),
                                      ),
                                      ...activeSupplies.map((
                                        MasterSupplyModel supply,
                                      ) {
                                        return DropdownMenuItem<String>(
                                          value: supply.id,
                                          child: Text(
                                            '${supply.nombre} · ${AppFormatters.labelFromKey(supply.unidadCompra)}',
                                          ),
                                        );
                                      }),
                                    ],
                                    onChanged: _saving
                                        ? null
                                        : (String? value) {
                                            setState(() {
                                              _selectedSupplyId = value ?? '';
                                            });
                                          },
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _cantidadController,
                                    enabled: !_saving,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    inputFormatters: <TextInputFormatter>[
                                      DecimalTextInputFormatter(
                                        decimalDigits: 3,
                                      ),
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Cantidad por persona',
                                      hintText: 'Ejemplo: 0.130',
                                      prefixIcon: Icon(Icons.scale_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: _saving
                                          ? null
                                          : () =>
                                                _addIngredient(activeSupplies),
                                      icon: const Icon(Icons.add),
                                      label: const Text('Agregar ingrediente'),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  if (_ingredients.isEmpty)
                                    const Text(
                                      'Agrega los insumos que componen la receta.',
                                    )
                                  else
                                    ..._ingredients.asMap().entries.map((
                                      MapEntry<int, RecipeIngredientModel>
                                      entry,
                                    ) {
                                      final int index = entry.key;
                                      final RecipeIngredientModel ingredient =
                                          entry.value;

                                      return Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .outline
                                                .withValues(alpha: 0.35),
                                          ),
                                        ),
                                        child: Row(
                                          children: <Widget>[
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: <Widget>[
                                                  Text(
                                                    ingredient.nombre,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    '${AppFormatters.quantity(ingredient.cantidadPorPorcion, ingredient.unidad)} por persona',
                                                  ),
                                                  Text(
                                                    'Costo por persona: '
                                                    '${AppFormatters.currency(ingredient.costoPorPorcion)}',
                                                  ),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Quitar',
                                              onPressed: _saving
                                                  ? null
                                                  : () {
                                                      setState(() {
                                                        _ingredients.removeAt(
                                                          index,
                                                        );
                                                      });
                                                    },
                                              icon: const Icon(
                                                Icons.delete_outline,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _saving
                                ? null
                                : () => _save(currentRecipe),
                            icon: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: Text(
                              _saving ? 'Guardando...' : 'Guardar receta',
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
                      child: Text('No se pudieron cargar insumos: $error'),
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
            return Center(child: Text('No se pudo cargar la receta: $error'));
          },
        ),
      ),
    );
  }
}
