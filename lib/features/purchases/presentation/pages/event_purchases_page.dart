import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/utils/app_navigation.dart';
import 'package:catering_app/features/purchases/data/models/event_purchase_model.dart';
import 'package:catering_app/features/purchases/presentation/providers/event_purchases_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventPurchasesPage extends ConsumerWidget {
  const EventPurchasesPage({required this.eventId, super.key});

  final String eventId;

  String _date(DateTime? value) {
    if (value == null) {
      return '-';
    }

    return '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/'
        '${value.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchasesState = ref.watch(eventPurchasesProvider(eventId));

    return AppBackScope(
      fallbackRoute: '/events/$eventId/menu-requirements',
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Volver',
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              AppNavigation.backOrGo(
                context,
                '/events/$eventId/menu-requirements',
              );
            },
          ),
          title: const Text('Compras reales'),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            context.push('/events/$eventId/purchases/create');
          },
          icon: const Icon(Icons.add_shopping_cart),
          label: const Text('Registrar compra'),
        ),
        body: SafeArea(
          child: purchasesState.when(
            data: (List<EventPurchaseModel> purchases) {
              final num total = purchases.fold<num>(0, (
                num sum,
                EventPurchaseModel purchase,
              ) {
                if (purchase.estado == AppEventPurchaseStatus.anulado) {
                  return sum;
                }

                return sum + purchase.totalReal;
              });

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: <Widget>[
                          const CircleAvatar(
                            backgroundColor: Color(0xFFFFE3D5),
                            foregroundColor: Color(0xFFE86A33),
                            child: Icon(Icons.shopping_bag_outlined),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Total real registrado',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Text(
                            AppFormatters.currency(total),
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (purchases.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(22),
                        child: Text(
                          'Todavía no hay compras registradas para este evento.',
                        ),
                      ),
                    )
                  else
                    ...purchases.map((EventPurchaseModel purchase) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      purchase.proveedorNombre,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.currency(purchase.totalReal),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text('Fecha: ${_date(purchase.fechaCompra)}'),
                              Text(
                                'Estado: ${AppFormatters.labelFromKey(purchase.estado)}',
                              ),
                              Text(
                                'Insumos recibidos: ${purchase.items.length}',
                              ),
                              if (purchase.observaciones.trim().isNotEmpty)
                                Text('Observación: ${purchase.observaciones}'),
                              const SizedBox(height: 10),
                              ...purchase.items.take(4).map((
                                EventPurchaseItemModel item,
                              ) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '• ${item.nombre}: '
                                    '${AppFormatters.quantity(item.cantidadComprada, item.unidad)} · '
                                    '${AppFormatters.currency(item.subtotalReal)}',
                                  ),
                                );
                              }),
                              if (purchase.items.length > 4)
                                Text(
                                  '+ ${purchase.items.length - 4} insumos más',
                                ),
                            ],
                          ),
                        ),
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
                child: Text('No se pudieron cargar compras: $error'),
              );
            },
          ),
        ),
      ),
    );
  }
}
