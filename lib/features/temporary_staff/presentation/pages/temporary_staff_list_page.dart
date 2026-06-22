import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/temporary_staff/data/models/temporary_staff_model.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/temporary_staff/presentation/providers/temporary_staff_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class TemporaryStaffListPage extends ConsumerStatefulWidget {
  const TemporaryStaffListPage({super.key});

  @override
  ConsumerState<TemporaryStaffListPage> createState() =>
      _TemporaryStaffListPageState();
}

class _TemporaryStaffListPageState
    extends ConsumerState<TemporaryStaffListPage> {
  final TextEditingController _searchController = TextEditingController();

  String _searchText = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TemporaryStaffModel> _filterStaff(List<TemporaryStaffModel> staffList) {
    final String query = _searchText.trim().toLowerCase();

    if (query.isEmpty) {
      return staffList;
    }

    return staffList.where((TemporaryStaffModel staff) {
      return staff.dni.toLowerCase().contains(query) ||
          staff.nombreCompleto.toLowerCase().contains(query) ||
          staff.funcion.toLowerCase().contains(query) ||
          staff.estadoRegistro.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<TemporaryStaffModel>> staffState = ref.watch(
      temporaryStaffStreamProvider,
    );

    return Scaffold(
      appBar: AppBar(title: const BrandedAppBarTitle('Personal temporal')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push(AppRoutes.temporaryStaffCreate);
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Personal'),
      ),
      body: SafeArea(
        child: staffState.when(
          data: (List<TemporaryStaffModel> staffList) {
            final List<TemporaryStaffModel> filteredStaff = _filterStaff(
              staffList,
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Buscar personal',
                        hintText: 'DNI, nombre, función o estado',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (String value) {
                        setState(() {
                          _searchText = value;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (filteredStaff.isEmpty)
                  const Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No hay personal temporal registrado.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...filteredStaff.map((TemporaryStaffModel staff) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TemporaryStaffCard(staff: staff),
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
                  'No se pudo cargar el personal temporal.\n$error',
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

class _TemporaryStaffCard extends ConsumerWidget {
  const _TemporaryStaffCard({required this.staff});

  final TemporaryStaffModel staff;

  Future<void> _delete({
    required BuildContext context,
    required WidgetRef ref,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Eliminar personal'),
          content: Text(
            'Se eliminará "${staff.nombreCompleto}". ¿Deseas continuar?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await ref
          .read(temporaryStaffRepositoryProvider)
          .deleteTemporaryStaff(staff.id);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Personal temporal eliminado.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar el personal: $error')),
        );
      }
    }
  }

  Color _statusColor(BuildContext context) {
    if (staff.estadoRegistro == AppTemporaryStaffStatus.verificado) {
      return Colors.green.shade700;
    }

    if (staff.estadoRegistro == AppTemporaryStaffStatus.bloqueado ||
        staff.estadoRegistro == AppTemporaryStaffStatus.inactivo) {
      return Theme.of(context).colorScheme.error;
    }

    if (staff.estadoRegistro == AppTemporaryStaffStatus.observado) {
      return Colors.orange.shade800;
    }

    return Theme.of(context).colorScheme.primary;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Color statusColor = _statusColor(context);

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          context.push('/temporary-staff/${staff.id}/edit');
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  CircleAvatar(
                    child: Icon(
                      staff.validadoPorApi
                          ? Icons.verified_outlined
                          : Icons.badge_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      staff.nombreCompleto.isEmpty
                          ? 'Personal sin nombre'
                          : staff.nombreCompleto,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editar',
                    onPressed: () {
                      context.push('/temporary-staff/${staff.id}/edit');
                    },
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Eliminar',
                    onPressed: () {
                      _delete(context: context, ref: ref);
                    },
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text('DNI: ${staff.dni}'),
              Text(
                'Función: ${staff.funcion.isEmpty ? '-' : AppFormatters.labelFromKey(staff.funcion)}',
              ),
              Text(
                'Teléfono: ${staff.telefono.isEmpty ? '-' : staff.telefono}',
              ),
              Text('Tarifa base: ${AppFormatters.currency(staff.tarifaBase)}'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  Chip(
                    label: Text(
                      AppFormatters.labelFromKey(staff.estadoRegistro),
                    ),
                    labelStyle: TextStyle(color: statusColor),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    label: Text(
                      staff.validadoPorApi ? 'DNI validado' : 'DNI no validado',
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    label: Text(staff.activo ? 'Activo' : 'Inactivo'),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    label: Text(
                      staff.consentimientoTratamientoDatos
                          ? 'Consentimiento registrado'
                          : 'Sin consentimiento',
                    ),
                    visualDensity: VisualDensity.compact,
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
