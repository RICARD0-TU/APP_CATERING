import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/utils/app_navigation.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/menu_planning/data/models/master_supply_model.dart';
import 'package:catering_app/features/menu_planning/data/models/menu_model.dart';
import 'package:catering_app/features/menu_planning/data/models/recipe_model.dart';
import 'package:catering_app/features/menu_planning/presentation/providers/menu_planning_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MenuPlanningPage extends ConsumerWidget {
  const MenuPlanningPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppBackScope(
      fallbackRoute: AppRoutes.adminDashboard,
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Volver',
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                AppNavigation.backOrGo(context, AppRoutes.adminDashboard);
              },
            ),
            title: const BrandedAppBarTitle('Menús, recetas e insumos'),
            bottom: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Color(0xFFFFE3D5),
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              tabs: <Widget>[
                Tab(text: 'Menús'),
                Tab(text: 'Recetas'),
                Tab(text: 'Insumos'),
              ],
            ),
          ),
          body: const SafeArea(
            child: TabBarView(
              children: <Widget>[_MenusTab(), _RecipesTab(), _SuppliesTab()],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenusTab extends ConsumerWidget {
  const _MenusTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<MenuModel>> state = ref.watch(menusStreamProvider);

    return state.when(
      data: (List<MenuModel> menus) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: <Widget>[
            _ActionHeader(
              title: 'Menús disponibles',
              subtitle:
                  'Registra los servicios que la empresa ofrece para eventos.',
              buttonText: 'Nuevo menú',
              icon: Icons.restaurant_menu,
              onPressed: () {
                context.push(AppRoutes.menuCreate);
              },
            ),
            const SizedBox(height: 12),
            if (menus.isEmpty)
              const _EmptyCard(text: 'Todavía no hay menús registrados.')
            else
              ...menus.map((MenuModel menu) => _MenuCard(menu: menu)),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stackTrace) {
        return Center(child: Text('No se pudieron cargar menús: $error'));
      },
    );
  }
}

class _RecipesTab extends ConsumerWidget {
  const _RecipesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<RecipeModel>> state = ref.watch(
      recipesStreamProvider,
    );

    return state.when(
      data: (List<RecipeModel> recipes) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: <Widget>[
            _ActionHeader(
              title: 'Recetas base',
              subtitle:
                  'Cada receta define cantidades por persona para calcular compras.',
              buttonText: 'Nueva receta',
              icon: Icons.soup_kitchen_outlined,
              onPressed: () {
                context.push(AppRoutes.recipeCreate);
              },
            ),
            const SizedBox(height: 12),
            if (recipes.isEmpty)
              const _EmptyCard(text: 'Todavía no hay recetas registradas.')
            else
              ...recipes.map((RecipeModel recipe) {
                return _RecipeCard(recipe: recipe);
              }),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stackTrace) {
        return Center(child: Text('No se pudieron cargar recetas: $error'));
      },
    );
  }
}

class _SuppliesTab extends ConsumerStatefulWidget {
  const _SuppliesTab();

  @override
  ConsumerState<_SuppliesTab> createState() => _SuppliesTabState();
}

class _SuppliesTabState extends ConsumerState<_SuppliesTab> {
  final TextEditingController _searchController = TextEditingController();

  String _searchText = '';
  String _selectedType = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MasterSupplyModel> _filterSupplies(List<MasterSupplyModel> supplies) {
    final String query = _normalize(_searchText);

    return supplies.where((MasterSupplyModel supply) {
      final bool matchesType =
          _selectedType.isEmpty || supply.tipoInsumo == _selectedType;

      if (!matchesType) {
        return false;
      }

      if (query.isEmpty) {
        return true;
      }

      final String searchable = _normalize(
        <String>[
          supply.codigo,
          supply.nombre,
          supply.categoria,
          supply.tipoInsumo,
          AppFormatters.labelFromKey(supply.tipoInsumo),
          supply.unidadCompra,
          AppFormatters.labelFromKey(supply.unidadCompra),
          supply.proveedorNombreSnapshot,
          supply.observaciones,
        ].join(' '),
      );

      return searchable.contains(query);
    }).toList();
  }

  Map<String, List<MasterSupplyModel>> _groupByType(
    List<MasterSupplyModel> supplies,
  ) {
    final Map<String, List<MasterSupplyModel>> grouped =
        <String, List<MasterSupplyModel>>{};

    for (final String type in AppSupplyType.values) {
      final List<MasterSupplyModel> typedSupplies = supplies
          .where((MasterSupplyModel supply) => supply.tipoInsumo == type)
          .toList();

      if (typedSupplies.isNotEmpty) {
        grouped[type] = typedSupplies;
      }
    }

    final List<MasterSupplyModel> unclassified = supplies
        .where(
          (MasterSupplyModel supply) =>
              !AppSupplyType.values.contains(supply.tipoInsumo),
        )
        .toList();

    if (unclassified.isNotEmpty) {
      grouped['sin_clasificacion'] = unclassified;
    }

    return grouped;
  }

  Map<String, int> _countByType(List<MasterSupplyModel> supplies) {
    return <String, int>{
      for (final String type in AppSupplyType.values)
        type: supplies
            .where((MasterSupplyModel supply) => supply.tipoInsumo == type)
            .length,
    };
  }

  IconData _iconByType(String type) {
    switch (type) {
      case AppSupplyType.perecible:
        return Icons.kitchen_outlined;
      case AppSupplyType.noPerecible:
        return Icons.inventory_2_outlined;
      case AppSupplyType.descartable:
        return Icons.flatware_outlined;
      case AppSupplyType.bebida:
        return Icons.local_drink_outlined;
      case AppSupplyType.equipo:
        return Icons.room_preferences_outlined;
      case AppSupplyType.alquiler:
        return Icons.handshake_outlined;
      case AppSupplyType.servicio:
        return Icons.support_agent_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  String _normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n');
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<MasterSupplyModel>> state = ref.watch(
      suppliesStreamProvider,
    );

    return state.when(
      data: (List<MasterSupplyModel> supplies) {
        final List<MasterSupplyModel> filteredSupplies = _filterSupplies(
          supplies,
        );
        final Map<String, List<MasterSupplyModel>> groupedSupplies =
            _groupByType(filteredSupplies);
        final Map<String, int> typeCounts = _countByType(supplies);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: <Widget>[
            _ActionHeader(
              title: 'Insumos maestros',
              subtitle:
                  'Base de alimentos, bebidas, descartables y servicios para recetas.',
              buttonText: 'Nuevo insumo',
              icon: Icons.inventory_2_outlined,
              onPressed: () {
                context.push(AppRoutes.supplyCreate);
              },
            ),
            const SizedBox(height: 12),
            _SupplySearchAndFilterCard(
              controller: _searchController,
              searchText: _searchText,
              selectedType: _selectedType,
              totalCount: supplies.length,
              filteredCount: filteredSupplies.length,
              typeCounts: typeCounts,
              iconByType: _iconByType,
              onSearchChanged: (String value) {
                setState(() {
                  _searchText = value;
                });
              },
              onClearSearch: () {
                _searchController.clear();
                setState(() {
                  _searchText = '';
                });
              },
              onTypeSelected: (String type) {
                setState(() {
                  _selectedType = type;
                });
              },
            ),
            const SizedBox(height: 12),
            if (supplies.isEmpty)
              const _EmptyCard(text: 'Todavía no hay insumos registrados.')
            else if (filteredSupplies.isEmpty)
              const _EmptyCard(
                text: 'No se encontraron insumos con esos filtros.',
              )
            else
              ...groupedSupplies.entries.expand((
                MapEntry<String, List<MasterSupplyModel>> entry,
              ) {
                return <Widget>[
                  _SupplyTypeHeader(
                    title: AppFormatters.labelFromKey(entry.key),
                    count: entry.value.length,
                    icon: _iconByType(entry.key),
                  ),
                  const SizedBox(height: 8),
                  ...entry.value.map((MasterSupplyModel supply) {
                    return _SupplyCard(supply: supply);
                  }),
                  const SizedBox(height: 4),
                ];
              }),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stackTrace) {
        return Center(child: Text('No se pudieron cargar insumos: $error'));
      },
    );
  }
}

class _SupplySearchAndFilterCard extends StatelessWidget {
  const _SupplySearchAndFilterCard({
    required this.controller,
    required this.searchText,
    required this.selectedType,
    required this.totalCount,
    required this.filteredCount,
    required this.typeCounts,
    required this.iconByType,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onTypeSelected,
  });

  final TextEditingController controller;
  final String searchText;
  final String selectedType;
  final int totalCount;
  final int filteredCount;
  final Map<String, int> typeCounts;
  final IconData Function(String type) iconByType;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onTypeSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              controller: controller,
              onChanged: onSearchChanged,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Buscar insumo',
                hintText: 'Nombre, categoría, unidad o proveedor',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchText.trim().isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        onPressed: onClearSearch,
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Icon(
                  Icons.filter_alt_outlined,
                  color: colors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Clasificación de insumos',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  '$filteredCount/$totalCount',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: const Icon(Icons.apps_outlined, size: 18),
                      label: Text('Todos ($totalCount)'),
                      selected: selectedType.isEmpty,
                      onSelected: (_) {
                        onTypeSelected('');
                      },
                    ),
                  ),
                  ...AppSupplyType.values.map((String type) {
                    final int count = typeCounts[type] ?? 0;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(iconByType(type), size: 18),
                        label: Text(
                          '${AppFormatters.labelFromKey(type)} ($count)',
                        ),
                        selected: selectedType == type,
                        onSelected: (_) {
                          onTypeSelected(type);
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupplyTypeHeader extends StatelessWidget {
  const _SupplyTypeHeader({
    required this.title,
    required this.count,
    required this.icon,
  });

  final String title;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 18,
            backgroundColor: colors.primary.withValues(alpha: 0.12),
            foregroundColor: colors.primary,
            child: Icon(icon, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
          ),
          Chip(
            visualDensity: VisualDensity.compact,
            label: Text('$count insumo${count == 1 ? '' : 's'}'),
          ),
        ],
      ),
    );
  }
}

class _ActionHeader extends StatelessWidget {
  const _ActionHeader({
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.icon,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final String buttonText;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  backgroundColor: const Color(0xFFFFE3D5),
                  foregroundColor: const Color(0xFFE86A33),
                  child: Icon(icon),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(subtitle),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add),
              label: Text(buttonText),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.menu});

  final MenuModel menu;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          context.push('/menu-planning/menus/${menu.id}/edit');
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _ReferenceImage(
                imageUrl: menu.imagenUrl,
                fallbackIcon: Icons.restaurant_menu,
              ),
              if (menu.imagenUrl.trim().isNotEmpty) const SizedBox(height: 14),
              _TitleRow(
                title: menu.nombre,
                trailing: AppFormatters.currency(menu.precioPorPersona),
              ),
              const SizedBox(height: 6),
              Text(menu.descripcion),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  Chip(
                    label: Text(AppFormatters.labelFromKey(menu.tipoServicio)),
                  ),
                  Chip(label: Text('Margen ${menu.margenSugerido}%')),
                  Chip(label: Text(menu.activo ? 'Activo' : 'Inactivo')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe});

  final RecipeModel recipe;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          context.push('/menu-planning/recipes/${recipe.id}/edit');
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _ReferenceImage(
                imageUrl: recipe.imagenUrl,
                fallbackIcon: Icons.soup_kitchen_outlined,
              ),
              if (recipe.imagenUrl.trim().isNotEmpty)
                const SizedBox(height: 14),
              _TitleRow(
                title: recipe.nombre,
                trailing: AppFormatters.currency(recipe.costoPorPorcion),
              ),
              const SizedBox(height: 8),
              Text('Porciones base: ${recipe.porcionesBase}'),
              const SizedBox(height: 10),
              Text(
                'Ingredientes: ${recipe.ingredientes.length}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...recipe.ingredientes.take(4).map((
                RecipeIngredientModel ingredient,
              ) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• ${ingredient.nombre}: '
                    '${AppFormatters.quantity(ingredient.cantidadPorPorcion, ingredient.unidad)} por persona',
                  ),
                );
              }),
              if (recipe.ingredientes.length > 4)
                Text('+ ${recipe.ingredientes.length - 4} ingredientes más'),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupplyCard extends StatelessWidget {
  const _SupplyCard({required this.supply});

  final MasterSupplyModel supply;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          context.push('/menu-planning/supplies/${supply.id}/edit');
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _ReferenceImage(
                imageUrl: supply.imagenUrl,
                fallbackIcon: Icons.inventory_2_outlined,
              ),
              if (supply.imagenUrl.trim().isNotEmpty)
                const SizedBox(height: 14),
              _TitleRow(
                title: supply.nombre,
                trailing: AppFormatters.currency(supply.costoReferencial),
              ),
              const SizedBox(height: 6),
              Text(supply.categoria),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  Chip(
                    label: Text(AppFormatters.labelFromKey(supply.tipoInsumo)),
                  ),
                  Chip(
                    label: Text(
                      AppFormatters.labelFromKey(supply.unidadCompra),
                    ),
                  ),
                  if (supply.requiereFrio)
                    const Chip(label: Text('Requiere frío')),
                  Chip(
                    label: Text(
                      'Compra ${supply.diasCompraAntesEvento} día(s) antes',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(width: 12),
        Text(trailing, style: const TextStyle(fontWeight: FontWeight.w900)),
      ],
    );
  }
}

class _ReferenceImage extends StatelessWidget {
  const _ReferenceImage({required this.imageUrl, required this.fallbackIcon});

  final String imageUrl;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final String url = imageUrl.trim();

    if (url.isEmpty) {
      return const SizedBox.shrink();
    }

    final ColorScheme colors = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stackTrace) {
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.08),
                  ),
                  child: Center(
                    child: Icon(fallbackIcon, color: colors.primary, size: 36),
                  ),
                );
              },
          loadingBuilder:
              (
                BuildContext context,
                Widget child,
                ImageChunkEvent? loadingProgress,
              ) {
                if (loadingProgress == null) {
                  return child;
                }

                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.08),
                  ),
                  child: const Center(child: CircularProgressIndicator()),
                );
              },
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(child: Text(text)),
      ),
    );
  }
}
