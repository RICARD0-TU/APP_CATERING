import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/payments/data/models/event_payment_model.dart';
import 'package:catering_app/features/payments/presentation/providers/payments_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class EventPaymentsSection extends ConsumerWidget {
  const EventPaymentsSection({required this.event, super.key});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsState = ref.watch(eventPaymentsByEventProvider(event.id));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: paymentsState.when(
          data: (List<EventPaymentModel> payments) {
            final _PaymentSummary summary = _calculateSummary(payments);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Pagos del evento',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Registrar pago',
                      onPressed: () {
                        context.push('/events/${event.id}/payments/create');
                      },
                      icon: const Icon(Icons.payments_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _SummaryChip(
                      label: 'Registrado',
                      value: _formatCurrency(summary.totalRegistrado),
                    ),
                    _SummaryChip(
                      label: 'Confirmado',
                      value: _formatCurrency(summary.totalConfirmado),
                    ),
                    _SummaryChip(
                      label: 'Devoluciones',
                      value: _formatCurrency(summary.totalDevoluciones),
                    ),
                    _SummaryChip(
                      label: 'Neto',
                      value: _formatCurrency(summary.neto),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (payments.isEmpty)
                  const Text('Este evento todavía no tiene pagos registrados.')
                else
                  ...payments.map((EventPaymentModel payment) {
                    return _PaymentTile(payment: payment);
                  }),
              ],
            );
          },
          loading: () {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            );
          },
          error: (Object error, StackTrace stackTrace) {
            return Text('No se pudieron cargar los pagos: $error');
          },
        ),
      ),
    );
  }

  _PaymentSummary _calculateSummary(List<EventPaymentModel> payments) {
    num totalRegistrado = 0;
    num totalConfirmado = 0;
    num totalDevoluciones = 0;

    for (final EventPaymentModel payment in payments) {
      if (payment.estado == AppPaymentStatus.anulado) {
        continue;
      }

      if (payment.tipo == 'devolucion') {
        totalDevoluciones += payment.monto;
        continue;
      }

      totalRegistrado += payment.monto;

      if (payment.estado == AppPaymentStatus.confirmado) {
        totalConfirmado += payment.monto;
      }
    }

    return _PaymentSummary(
      totalRegistrado: totalRegistrado,
      totalConfirmado: totalConfirmado,
      totalDevoluciones: totalDevoluciones,
      neto: totalRegistrado - totalDevoluciones,
    );
  }

  static String _formatCurrency(num value) {
    return AppFormatters.currency(value);
  }
}

class _PaymentTile extends ConsumerWidget {
  const _PaymentTile({required this.payment});

  final EventPaymentModel payment;

  Future<void> _updateStatus({
    required BuildContext context,
    required WidgetRef ref,
    required String status,
  }) async {
    try {
      await ref
          .read(eventPaymentsRepositoryProvider)
          .updatePaymentStatus(
            eventId: payment.eventId,
            paymentId: payment.id,
            status: status,
          );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Estado del pago actualizado.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo actualizar el pago: $error')),
        );
      }
    }
  }

  Future<void> _delete({
    required BuildContext context,
    required WidgetRef ref,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Eliminar pago'),
          content: Text(
            'Se eliminará el pago "${payment.concepto}". ¿Deseas continuar?',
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
          .read(eventPaymentsRepositoryProvider)
          .deletePayment(eventId: payment.eventId, paymentId: payment.id);

      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Pago eliminado.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar el pago: $error')),
        );
      }
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return '-';
    }

    return DateFormat('dd/MM/yyyy').format(date);
  }

  String _formatCurrency(num value) {
    return AppFormatters.currency(value);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  payment.concepto.isEmpty
                      ? 'Pago sin concepto'
                      : payment.concepto,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Eliminar pago',
                onPressed: () {
                  _delete(context: context, ref: ref);
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Tipo: ${AppFormatters.labelFromKey(payment.tipo)}'),
          Text('Método: ${AppFormatters.labelFromKey(payment.metodoPago)}'),
          Text('Monto: ${_formatCurrency(payment.monto)}'),
          Text('Fecha de pago: ${_formatDate(payment.fechaPago)}'),
          if (payment.observaciones.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text('Observaciones: ${payment.observaciones}'),
          ],
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey<String>('${payment.id}-${payment.estado}'),
            initialValue: AppPaymentStatus.values.contains(payment.estado)
                ? payment.estado
                : AppPaymentStatus.pendiente,
            decoration: const InputDecoration(
              labelText: 'Estado del pago',
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            items: AppPaymentStatus.values.map((String status) {
              return DropdownMenuItem<String>(
                value: status,
                child: Text(AppFormatters.labelFromKey(status)),
              );
            }).toList(),
            onChanged: (String? value) {
              if (value == null) {
                return;
              }

              _updateStatus(context: context, ref: ref, status: value);
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label: $value'),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _PaymentSummary {
  const _PaymentSummary({
    required this.totalRegistrado,
    required this.totalConfirmado,
    required this.totalDevoluciones,
    required this.neto,
  });

  final num totalRegistrado;
  final num totalConfirmado;
  final num totalDevoluciones;
  final num neto;
}
