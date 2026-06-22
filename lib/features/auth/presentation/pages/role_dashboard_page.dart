import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class RoleDashboardPage extends ConsumerStatefulWidget {
  const RoleDashboardPage({required this.role, super.key});

  final String role;

  @override
  ConsumerState<RoleDashboardPage> createState() => _RoleDashboardPageState();
}

class _RoleDashboardPageState extends ConsumerState<RoleDashboardPage> {
  DateTime? _lastBackPress;

  Future<void> _signOut() async {
    await ref.read(authRepositoryProvider).signOut();

    if (mounted) {
      context.go(AppRoutes.login);
    }
  }

  void _handleSystemBack(bool didPop, Object? result) {
    if (didPop) {
      return;
    }

    final DateTime now = DateTime.now();
    final bool shouldExit =
        _lastBackPress != null &&
        now.difference(_lastBackPress!) < const Duration(seconds: 2);

    if (!shouldExit) {
      _lastBackPress = now;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Presiona atrás otra vez para salir.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<AppUserModel?> userState = ref.watch(
      currentAppUserProvider,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _handleSystemBack,
      child: Scaffold(
        appBar: AppBar(
          title: BrandedAppBarTitle(_titleByRole(widget.role)),
          actions: <Widget>[
            IconButton(
              tooltip: 'Mi perfil',
              onPressed: () {
                context.push(AppRoutes.profile);
              },
              icon: const Icon(Icons.account_circle_outlined),
            ),
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: _signOut,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        bottomNavigationBar: _DashboardBottomNavigation(
          role: widget.role,
          selectedIndex: 0,
          onSelected: _openBottomDestination,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: <Widget>[
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: userState.when(
                    data: (AppUserModel? user) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          BrandLogo(
                            size: 54,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  _welcomeTitle(user),
                                  style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Chip(
                                  avatar: const Icon(
                                    Icons.verified_user_outlined,
                                  ),
                                  label: Text(
                                    'Rol activo: ${AppFormatters.labelFromKey(widget.role)}',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                    loading: () {
                      return const LinearProgressIndicator();
                    },
                    error: (Object error, StackTrace stackTrace) {
                      return Text('No se pudo cargar usuario: $error');
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.only(left: 2, bottom: 10),
                child: Text(
                  'Accesos rápidos',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
              ),
              ..._buildRoleOptions(context),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRoleOptions(BuildContext context) {
    if (widget.role == AppRoles.admin) {
      return <Widget>[
        _DashboardOption(
          icon: Icons.dashboard_outlined,
          title: 'Reportes administrativos',
          subtitle:
              'Ver indicadores de eventos, pagos, costos, proveedores, personal e incidencias.',
          onTap: () {
            context.push(AppRoutes.reports);
          },
        ),
        const SizedBox(height: 12),
        _DashboardOption(
          icon: Icons.menu_book_outlined,
          title: 'Menús y recetas',
          subtitle:
              'Registrar menús, recetas base e insumos maestros para calcular compras por evento.',
          onTap: () {
            context.push(AppRoutes.menuPlanning);
          },
        ),
        const SizedBox(height: 12),
        _DashboardOption(
          icon: Icons.event_note_outlined,
          title: 'Gestionar eventos',
          subtitle:
              'Crear, editar y controlar eventos, staff, cocina, pagos, inventario y cierre.',
          onTap: () {
            context.push(AppRoutes.events);
          },
        ),
        const SizedBox(height: 12),
        _DashboardOption(
          icon: Icons.manage_accounts_outlined,
          title: 'Usuarios y empleados',
          subtitle:
              'Crear correos de acceso, asignar roles y revisar personal activo.',
          onTap: () {
            context.push(AppRoutes.users);
          },
        ),
        const SizedBox(height: 12),
        _DashboardOption(
          icon: Icons.shopping_cart_checkout_outlined,
          title: 'Cotizador rapido',
          subtitle:
              'Buscar servicios, armar carrito, ver recomendados y total estimado.',
          onTap: () {
            context.push(AppRoutes.quickQuote);
          },
        ),
        const SizedBox(height: 12),
        _DashboardOption(
          icon: Icons.business_center_outlined,
          title: 'Proveedores externos',
          subtitle:
              'Registrar y homologar proveedores de mobiliario, bebidas, menaje, alimentos y servicios.',
          onTap: () {
            context.push(AppRoutes.suppliers);
          },
        ),
        const SizedBox(height: 12),
        _DashboardOption(
          icon: Icons.groups_outlined,
          title: 'Personal temporal',
          subtitle:
              'Registrar mozos, bartenders, apoyo logístico, cocina, limpieza y supervisores temporales.',
          onTap: () {
            context.push(AppRoutes.temporaryStaff);
          },
        ),
        const SizedBox(height: 12),
        _DashboardOption(
          icon: Icons.badge_outlined,
          title: 'Registro DNI/RUC',
          subtitle:
              'Validar formato local y guardar historial sin API RENIEC/SUNAT.',
          onTap: () {
            context.push(AppRoutes.documentLookup);
          },
        ),
        const SizedBox(height: 12),
        _DashboardOption(
          icon: Icons.sensors_outlined,
          title: 'Sensores del movil',
          subtitle:
              'Ver valores de acelerometro, giroscopio, magnetometro y User Accel.',
          onTap: () {
            context.push(AppRoutes.mobileSensors);
          },
        ),
      ];
    }

    if (widget.role == AppRoles.cocina) {
      return <Widget>[
        _DashboardOption(
          icon: Icons.restaurant_menu,
          title: 'Ver producción de cocina',
          subtitle:
              'Consultar eventos asignados, menú, restricciones, tareas e incidencias.',
          onTap: () {
            context.push(AppRoutes.kitchenAssignments);
          },
        ),
      ];
    }

    if (widget.role == AppRoles.staff) {
      return <Widget>[
        _DashboardOption(
          icon: Icons.assignment_ind_outlined,
          title: 'Mis eventos asignados',
          subtitle:
              'Ver hoja de ruta, registrar check-in/check-out, tareas e incidencias.',
          onTap: () {
            context.push(AppRoutes.staffAssignments);
          },
        ),
      ];
    }

    return <Widget>[
      const Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('No hay opciones disponibles para este rol.'),
        ),
      ),
    ];
  }

  String _titleByRole(String role) {
    if (role == AppRoles.admin) {
      return 'Panel administrador';
    }

    if (role == AppRoles.cocina) {
      return 'Panel cocina';
    }

    if (role == AppRoles.staff) {
      return 'Panel staff';
    }

    return 'Panel';
  }

  String _welcomeTitle(AppUserModel? user) {
    if (widget.role == AppRoles.admin) {
      return 'Bienvenido, admin';
    }

    final String? name = user?.nombreCompleto.trim();
    if (name == null || name.isEmpty) {
      return 'Bienvenido';
    }

    return 'Bienvenido, $name';
  }

  void _openBottomDestination(int index) {
    final List<_BottomDestination> destinations = _bottomDestinations(
      widget.role,
    );

    if (index < 0 || index >= destinations.length || index == 0) {
      return;
    }

    context.push(destinations[index].route);
  }
}

class _DashboardBottomNavigation extends StatelessWidget {
  const _DashboardBottomNavigation({
    required this.role,
    required this.selectedIndex,
    required this.onSelected,
  });

  final String role;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final List<_BottomDestination> destinations = _bottomDestinations(role);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Container(
        height: 74,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: destinations.indexed.map(((int, _BottomDestination) entry) {
            final int index = entry.$1;
            final _BottomDestination destination = entry.$2;
            final bool selected = index == selectedIndex;

            return Expanded(
              child: _BottomNavButton(
                destination: destination,
                selected: selected,
                selectedColor: colors.primary,
                onTap: () {
                  onSelected(index);
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _BottomNavButton extends StatelessWidget {
  const _BottomNavButton({
    required this.destination,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  final _BottomDestination destination;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color contentColor = selected
        ? selectedColor
        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.72);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 48 : 40,
              height: 30,
              decoration: BoxDecoration(
                color: selected
                    ? selectedColor.withValues(alpha: 0.18)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                selected ? destination.selectedIcon : destination.icon,
                size: 23,
                color: contentColor,
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              width: 64,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  destination.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: contentColor,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomDestination {
  const _BottomDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
}

List<_BottomDestination> _bottomDestinations(String role) {
  if (role == AppRoles.admin) {
    return const <_BottomDestination>[
      _BottomDestination(
        label: 'Inicio',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        route: AppRoutes.adminDashboard,
      ),
      _BottomDestination(
        label: 'Eventos',
        icon: Icons.event_note_outlined,
        selectedIcon: Icons.event_note,
        route: AppRoutes.events,
      ),
      _BottomDestination(
        label: 'Usuarios',
        icon: Icons.groups_outlined,
        selectedIcon: Icons.groups,
        route: AppRoutes.users,
      ),
      _BottomDestination(
        label: 'Proveed.',
        icon: Icons.business_center_outlined,
        selectedIcon: Icons.business_center,
        route: AppRoutes.suppliers,
      ),
      _BottomDestination(
        label: 'Reportes',
        icon: Icons.query_stats_outlined,
        selectedIcon: Icons.query_stats,
        route: AppRoutes.reports,
      ),
    ];
  }

  if (role == AppRoles.cocina) {
    return const <_BottomDestination>[
      _BottomDestination(
        label: 'Inicio',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
        route: AppRoutes.kitchenDashboard,
      ),
      _BottomDestination(
        label: 'Cocina',
        icon: Icons.restaurant_menu,
        selectedIcon: Icons.restaurant,
        route: AppRoutes.kitchenAssignments,
      ),
    ];
  }

  return const <_BottomDestination>[
    _BottomDestination(
      label: 'Inicio',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      route: AppRoutes.staffDashboard,
    ),
    _BottomDestination(
      label: 'Eventos',
      icon: Icons.assignment_ind_outlined,
      selectedIcon: Icons.assignment_ind,
      route: AppRoutes.staffAssignments,
    ),
  ];
}

class _DashboardOption extends StatelessWidget {
  const _DashboardOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
