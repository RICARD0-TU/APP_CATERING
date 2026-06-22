import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:catering_app/features/users/presentation/providers/users_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class UsersListPage extends ConsumerStatefulWidget {
  const UsersListPage({super.key});

  @override
  ConsumerState<UsersListPage> createState() => _UsersListPageState();
}

class _UsersListPageState extends ConsumerState<UsersListPage> {
  String _selectedRole = 'todos';

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<AppUserModel>> usersState = ref.watch(
      usersStreamProvider,
    );

    return Scaffold(
      appBar: AppBar(title: const BrandedAppBarTitle('Usuarios')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push(AppRoutes.userCreate);
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nuevo usuario'),
      ),
      body: SafeArea(
        child: usersState.when(
          data: (List<AppUserModel> users) {
            final List<AppUserModel> filteredUsers = _selectedRole == 'todos'
                ? users
                : users.where((AppUserModel user) {
                    return user.hasRole(_selectedRole);
                  }).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                _UsersSummaryCard(users: users),
                const SizedBox(height: 12),
                _RoleFilter(
                  selectedRole: _selectedRole,
                  onChanged: (String role) {
                    setState(() {
                      _selectedRole = role;
                    });
                  },
                ),
                const SizedBox(height: 12),
                if (filteredUsers.isEmpty)
                  const _EmptyUsersCard()
                else
                  ...filteredUsers.map((AppUserModel user) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _UserCard(user: user),
                    );
                  }),
              ],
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
                  'No se pudieron cargar los usuarios.\n$error',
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

class _UsersSummaryCard extends StatelessWidget {
  const _UsersSummaryCard({required this.users});

  final List<AppUserModel> users;

  @override
  Widget build(BuildContext context) {
    final int activeUsers = users.where((AppUserModel user) {
      return user.activo;
    }).length;
    final int staffUsers = users.where((AppUserModel user) {
      return user.hasRole(AppRoles.staff);
    }).length;
    final int kitchenUsers = users.where((AppUserModel user) {
      return user.hasRole(AppRoles.cocina);
    }).length;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                BrandLogo(
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Equipo operativo',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text('Correos, roles y accesos de empleados'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: _UserStat(label: 'Activos', value: '$activeUsers'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _UserStat(label: 'Staff', value: '$staffUsers'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _UserStat(label: 'Cocina', value: '$kitchenUsers'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleFilter extends StatelessWidget {
  const _RoleFilter({required this.selectedRole, required this.onChanged});

  final String selectedRole;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SegmentedButton<String>(
        segments: <ButtonSegment<String>>[
          const ButtonSegment<String>(
            value: 'todos',
            icon: Icon(Icons.groups_outlined),
            label: Text('Todos'),
          ),
          ...AppRoles.allRoles.map((String role) {
            return ButtonSegment<String>(
              value: role,
              icon: Icon(_roleIcon(role)),
              label: Text(AppFormatters.labelFromKey(role)),
            );
          }),
        ],
        selected: <String>{selectedRole},
        onSelectionChanged: (Set<String> values) {
          onChanged(values.first);
        },
      ),
    );
  }

  IconData _roleIcon(String role) {
    if (role == AppRoles.admin) {
      return Icons.admin_panel_settings_outlined;
    }
    if (role == AppRoles.cocina) {
      return Icons.restaurant_menu;
    }
    return Icons.assignment_ind_outlined;
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user});

  final AppUserModel user;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CircleAvatar(
              backgroundColor: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.12),
              child: Icon(
                user.activo ? Icons.person_outline : Icons.person_off_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    user.nombreCompleto,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(user.email),
                  if (user.telefono.isNotEmpty) Text(user.telefono),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      Chip(
                        avatar: const Icon(Icons.verified_user_outlined),
                        label: Text(
                          AppFormatters.labelFromKey(user.rolPrincipal),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      Chip(
                        avatar: Icon(
                          user.activo
                              ? Icons.check_circle_outline
                              : Icons.cancel_outlined,
                        ),
                        label: Text(user.activo ? 'Activo' : 'Inactivo'),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserStat extends StatelessWidget {
  const _UserStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD8DEE9)),
      ),
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _EmptyUsersCard extends StatelessWidget {
  const _EmptyUsersCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Text('No hay usuarios para este filtro.'),
      ),
    );
  }
}
