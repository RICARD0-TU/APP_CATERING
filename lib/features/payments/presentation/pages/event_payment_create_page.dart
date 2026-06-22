import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/events/data/models/event_model.dart';
import 'package:catering_app/features/events/presentation/providers/events_providers.dart';
import 'package:catering_app/features/payments/data/models/event_payment_model.dart';
import 'package:catering_app/features/payments/presentation/providers/payments_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class EventPaymentCreatePage extends ConsumerStatefulWidget {
  const EventPaymentCreatePage({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<EventPaymentCreatePage> createState() =>
      _EventPaymentCreatePageState();
}

class _EventPaymentCreatePageState
    extends ConsumerState<EventPaymentCreatePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _conceptoController = TextEditingController();
  final TextEditingController _montoController = TextEditingController();
  final TextEditingController _observacionesController =
      TextEditingController();

  String _tipo = 'adelanto';
  String _metodoPago = 'transferencia';
  String _estado = AppPaymentStatus.registrado;
  DateTime _fechaPago = DateTime.now();
  bool _isSaving = false;

  static const List<String> _tipos = <String>[
    'adelanto',
    'saldo',
    'adicional',
    'devolucion',
  ];

  static const List<String> _metodosPago = <String>[
    'efectivo',
    'transferencia',
    'yape',
    'plin',
    'tarjeta',
    'otro',
  ];

  @override
  void dispose() {
    _conceptoController.dispose();
    _montoController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  Future<void> _selectPaymentDate() async {
    final DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: _fechaPago,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 2),
    );

    if (selectedDate == null) {
      return;
    }

    setState(() {
      _fechaPago = selectedDate;
    });
  }

  Future<void> _save(EventModel event) async {
    final FormState? form = _formKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    final User? currentUser = ref.read(authRepositoryProvider).currentUser;

    if (currentUser == null) {
      _showMessage('No se encontró una sesión activa.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final EventPaymentModel payment = EventPaymentModel(
      id: '',
      eventId: widget.eventId,
      tipo: _tipo,
      concepto: _conceptoController.text.trim(),
      metodoPago: _metodoPago,
      monto: AppFormatters.parseDecimal(_montoController.text),
      estado: _estado,
      observaciones: _observacionesController.text.trim(),
      registradoPor: currentUser.uid,
      fechaPago: _fechaPago,
      fechaCreacion: null,
      fechaActualizacion: null,
    );

    try {
      await ref
          .read(eventPaymentsRepositoryProvider)
          .createPayment(payment: payment);

      if (!mounted) {
        return;
      }

      _showMessage('Pago registrado correctamente.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/${event.id}');
      }
    } catch (error) {
      _showMessage('No se pudo registrar el pago: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String? _requiredText(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }

    return null;
  }

  String? _requiredAmount(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }

    if (!AppFormatters.isValidDecimalInput(text)) {
      return 'Ingresa un monto válido mayor a cero.';
    }

    final num amount = AppFormatters.parseDecimal(text);

    if (amount <= 0) {
      return 'Ingresa un monto válido mayor a cero.';
    }

    return null;
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<EventModel?> eventState = ref.watch(
      eventByIdStreamProvider(widget.eventId),
    );

    final String selectedDateText = DateFormat('dd/MM/yyyy').format(_fechaPago);

    return Scaffold(
      appBar: AppBar(title: const Text('Registrar pago')),
      body: SafeArea(
        child: eventState.when(
          data: (EventModel? event) {
            if (event == null) {
              return const Center(child: Text('El evento no existe.'));
            }

            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: <Widget>[
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            event.clienteNombre,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('Evento: ${event.tipoEvento}'),
                          Text(
                            'Fecha: ${event.fechaEvento == null ? '-' : DateFormat('dd/MM/yyyy').format(event.fechaEvento!)}',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: <Widget>[
                          DropdownButtonFormField<String>(
                            initialValue: _tipo,
                            decoration: const InputDecoration(
                              labelText: 'Tipo de pago',
                              prefixIcon: Icon(Icons.receipt_long_outlined),
                            ),
                            items: _tipos.map((String tipo) {
                              return DropdownMenuItem<String>(
                                value: tipo,
                                child: Text(AppFormatters.labelFromKey(tipo)),
                              );
                            }).toList(),
                            onChanged: _isSaving
                                ? null
                                : (String? value) {
                                    if (value == null) {
                                      return;
                                    }

                                    setState(() {
                                      _tipo = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _conceptoController,
                            validator: _requiredText,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              labelText: 'Concepto',
                              hintText: 'Ejemplo: adelanto del 50%',
                              prefixIcon: Icon(Icons.description_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _metodoPago,
                            decoration: const InputDecoration(
                              labelText: 'Método de pago',
                              prefixIcon: Icon(Icons.account_balance_wallet),
                            ),
                            items: _metodosPago.map((String metodo) {
                              return DropdownMenuItem<String>(
                                value: metodo,
                                child: Text(AppFormatters.labelFromKey(metodo)),
                              );
                            }).toList(),
                            onChanged: _isSaving
                                ? null
                                : (String? value) {
                                    if (value == null) {
                                      return;
                                    }

                                    setState(() {
                                      _metodoPago = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _montoController,
                            validator: _requiredAmount,
                            enabled: !_isSaving,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: <TextInputFormatter>[
                              DecimalTextInputFormatter(),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Monto',
                              hintText: '500.00',
                              prefixText: 'S/ ',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _isSaving ? null : _selectPaymentDate,
                            icon: const Icon(Icons.calendar_today),
                            label: Text('Fecha de pago: $selectedDateText'),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _estado,
                            decoration: const InputDecoration(
                              labelText: 'Estado',
                              prefixIcon: Icon(Icons.flag_outlined),
                            ),
                            items: AppPaymentStatus.values.map((String status) {
                              return DropdownMenuItem<String>(
                                value: status,
                                child: Text(AppFormatters.labelFromKey(status)),
                              );
                            }).toList(),
                            onChanged: _isSaving
                                ? null
                                : (String? value) {
                                    if (value == null) {
                                      return;
                                    }

                                    setState(() {
                                      _estado = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _observacionesController,
                            enabled: !_isSaving,
                            minLines: 3,
                            maxLines: 5,
                            decoration: const InputDecoration(
                              labelText: 'Observaciones',
                              prefixIcon: Icon(Icons.notes_outlined),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () {
                            _save(event);
                          },
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_isSaving ? 'Guardando...' : 'Guardar pago'),
                  ),
                ],
              ),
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
