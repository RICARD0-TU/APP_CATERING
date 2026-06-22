import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/suppliers/data/models/supplier_model.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/suppliers/presentation/providers/suppliers_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SuppliersListPage extends ConsumerStatefulWidget {
  const SuppliersListPage({super.key});

  @override
  ConsumerState<SuppliersListPage> createState() => _SuppliersListPageState();
}

class _SuppliersListPageState extends ConsumerState<SuppliersListPage> {
  final TextEditingController _searchController = TextEditingController();

  String _searchText = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SupplierModel> _filterSuppliers(List<SupplierModel> suppliers) {
    final String query = _searchText.trim().toLowerCase();

    if (query.isEmpty) {
      return suppliers;
    }

    return suppliers.where((SupplierModel supplier) {
      return supplier.ruc.toLowerCase().contains(query) ||
          supplier.razonSocial.toLowerCase().contains(query) ||
          supplier.rubro.toLowerCase().contains(query) ||
          supplier.estadoHomologacion.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<SupplierModel>> suppliersState = ref.watch(
      suppliersStreamProvider,
    );

    return Scaffold(
      appBar: AppBar(title: const BrandedAppBarTitle('Proveedores externos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push(AppRoutes.supplierCreate);
        },
        icon: const Icon(Icons.add_business_outlined),
        label: const Text('Proveedor'),
      ),
      body: SafeArea(
        child: suppliersState.when(
          data: (List<SupplierModel> suppliers) {
            final List<SupplierModel> filteredSuppliers = _filterSuppliers(
              suppliers,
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
                        labelText: 'Buscar proveedor',
                        hintText: 'RUC, razón social, rubro o estado',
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
                if (filteredSuppliers.isEmpty)
                  const Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No hay proveedores registrados.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...filteredSuppliers.map((SupplierModel supplier) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _SupplierCard(supplier: supplier),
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
                  'No se pudieron cargar los proveedores.\n$error',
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

class _SupplierCard extends ConsumerWidget {
  const _SupplierCard({required this.supplier});

  final SupplierModel supplier;

  Future<void> _delete({
    required BuildContext context,
    required WidgetRef ref,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Eliminar proveedor'),
          content: Text(
            'Se eliminará "${supplier.razonSocial}". ¿Deseas continuar?',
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
      await ref.read(suppliersRepositoryProvider).deleteSupplier(supplier.id);

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Proveedor eliminado.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar el proveedor: $error')),
        );
      }
    }
  }

  Color _statusColor(BuildContext context) {
    if (supplier.estadoHomologacion == AppSupplierStatus.verificado) {
      return Colors.green.shade700;
    }

    if (supplier.estadoHomologacion == AppSupplierStatus.bloqueado ||
        supplier.estadoHomologacion == AppSupplierStatus.inactivo) {
      return Theme.of(context).colorScheme.error;
    }

    if (supplier.estadoHomologacion == AppSupplierStatus.observado) {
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
          context.push('/suppliers/${supplier.id}/edit');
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
                      supplier.validadoPorApi
                          ? Icons.verified_outlined
                          : Icons.business_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      supplier.razonSocial.isEmpty
                          ? 'Proveedor sin razón social'
                          : supplier.razonSocial,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editar',
                    onPressed: () {
                      context.push('/suppliers/${supplier.id}/edit');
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
              Text('RUC: ${supplier.ruc}'),
              Text(
                'Rubro: ${supplier.rubro.isEmpty ? '-' : AppFormatters.labelFromKey(supplier.rubro)}',
              ),
              Text(
                'Contacto: ${supplier.contactoNombre.isEmpty ? '-' : supplier.contactoNombre}',
              ),
              Text(
                'Teléfono: ${supplier.contactoTelefono.isEmpty ? '-' : supplier.contactoTelefono}',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  Chip(
                    label: Text(
                      AppFormatters.labelFromKey(supplier.estadoHomologacion),
                    ),
                    labelStyle: TextStyle(color: statusColor),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    label: Text(
                      supplier.validadoPorApi
                          ? 'RUC validado'
                          : 'RUC no validado',
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    label: Text(supplier.activo ? 'Activo' : 'Inactivo'),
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
