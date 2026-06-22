import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/closure/data/models/event_closure_summary_model.dart';
import 'package:catering_app/features/closure/presentation/providers/closure_providers.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EventClosurePage extends ConsumerStatefulWidget {
  const EventClosurePage({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<EventClosurePage> createState() => _EventClosurePageState();
}

class _EventClosurePageState extends ConsumerState<EventClosurePage> {
  bool _isClosing = false;

  Future<void> _closeEvent(EventClosureSummaryModel summary) async {
    final User? currentUser = ref.read(authRepositoryProvider).currentUser;

    if (currentUser == null) {
      _showMessage('No se encontró una sesión activa.');
      return;
    }

    if (!summary.canClose) {
      _showMessage(summary.bloqueoPrincipal);
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cerrar evento'),
          content: const Text(
            'El evento cambiará a estado cerrado. ¿Deseas continuar?',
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
              child: const Text('Cerrar evento'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _isClosing = true;
    });

    try {
      await ref
          .read(eventClosureRepositoryProvider)
          .closeEvent(eventId: widget.eventId, closedBy: currentUser.uid);

      ref.invalidate(eventClosureSummaryProvider(widget.eventId));

      if (!mounted) {
        return;
      }

      _showMessage('Evento cerrado correctamente.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/${widget.eventId}');
      }
    } catch (error) {
      _showMessage('No se pudo cerrar el evento: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isClosing = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _currency(num value) {
    return AppFormatters.currency(value);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<EventModel?> eventState = ref.watch(
      eventByIdStreamProvider(widget.eventId),
    );

    final AsyncValue<EventClosureSummaryModel> summaryState = ref.watch(
      eventClosureSummaryProvider(widget.eventId),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Cierre operativo')),
      body: SafeArea(
        child: eventState.when(
          data: (EventModel? event) {
            if (event == null) {
              return const Center(child: Text('El evento no existe.'));
            }

            return summaryState.when(
              data: (EventClosureSummaryModel summary) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: <Widget>[
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              event.clienteNombre,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('Tipo: ${event.tipoEvento}'),
                            Text(
                              'Estado actual: ${AppFormatters.labelFromKey(event.estado)}',
                            ),
                            const SizedBox(height: 16),
                            Text(
                              summary.bloqueoPrincipal,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: summary.canClose
                                    ? Colors.green.shade700
                                    : Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SummaryCard(
                      title: 'Checklist',
                      rows: <_SummaryRow>[
                        _SummaryRow(
                          'Total de tareas',
                          summary.totalTareas.toString(),
                        ),
                        _SummaryRow(
                          'Tareas completadas',
                          summary.tareasCompletadas.toString(),
                        ),
                        _SummaryRow(
                          'Críticas/obligatorias pendientes',
                          summary.tareasCriticasPendientes.toString(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SummaryCard(
                      title: 'Incidencias e inventario',
                      rows: <_SummaryRow>[
                        _SummaryRow(
                          'Incidencias abiertas',
                          summary.incidenciasAbiertas.toString(),
                        ),
                        _SummaryRow(
                          'Inventario observado',
                          summary.inventarioObservado.toString(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SummaryCard(
                      title: 'Resumen financiero',
                      rows: <_SummaryRow>[
                        _SummaryRow(
                          'Pagos registrados',
                          _currency(summary.totalPagosRegistrado),
                        ),
                        _SummaryRow(
                          'Pagos confirmados',
                          _currency(summary.totalPagosConfirmado),
                        ),
                        _SummaryRow(
                          'Devoluciones',
                          _currency(summary.totalDevoluciones),
                        ),
                        _SummaryRow('Neto', _currency(summary.netoPagos)),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed:
                          _isClosing ||
                              !summary.canClose ||
                              event.estado == AppEventStatus.cerrado
                          ? null
                          : () {
                              _closeEvent(summary);
                            },
                      icon: _isClosing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock_outline),
                      label: Text(
                        event.estado == AppEventStatus.cerrado
                            ? 'Evento cerrado'
                            : _isClosing
                            ? 'Cerrando...'
                            : 'Cerrar evento',
                      ),
                    ),
                    if (!summary.canClose) ...<Widget>[
                      const SizedBox(height: 12),
                      const Text(
                        'Para cerrar el evento, completa u omite las tareas críticas/obligatorias pendientes y resuelve o rechaza las incidencias abiertas.',
                        textAlign: TextAlign.center,
                      ),
                    ],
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
                      'No se pudo validar el cierre.\n$error',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              },
            );
          },
          loading: () {
            return const Center(child: CircularProgressIndicator());
          },
          error: (Object error, StackTrace stackTrace) {
            return Center(child: Text('No se pudo cargar evento: $error'));
          },
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.rows});

  final String title;
  final List<_SummaryRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ...rows.map((_SummaryRow row) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: <Widget>[
                    Expanded(child: Text(row.label)),
                    Text(
                      row.value,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow {
  const _SummaryRow(this.label, this.value);

  final String label;
  final String value;
}
