import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/documents/data/models/document_lookup_result_model.dart';
import 'package:catering_app/features/documents/presentation/providers/document_lookup_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class DocumentLookupPage extends ConsumerStatefulWidget {
  const DocumentLookupPage({super.key});

  @override
  ConsumerState<DocumentLookupPage> createState() => _DocumentLookupPageState();
}

class _DocumentLookupPageState extends ConsumerState<DocumentLookupPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _documentController = TextEditingController();

  String _tipoDocumento = 'DNI';
  bool _isSearching = false;
  DocumentLookupResultModel? _lastResult;

  @override
  void dispose() {
    _documentController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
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
      _isSearching = true;
      _lastResult = null;
    });

    try {
      final DocumentLookupResultModel result = await ref
          .read(documentLookupRepositoryProvider)
          .lookupDocument(
            tipoDocumento: _tipoDocumento,
            numeroDocumento: _documentController.text.trim(),
            consultadoPor: currentUser.uid,
          );

      setState(() {
        _lastResult = result;
      });

      await ref.read(documentLookupRepositoryProvider).saveValidation(result);

      _showMessage(result.mensaje);
    } catch (error) {
      _showMessage('No se pudo validar el documento: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  String? _validateDocument(String? value) {
    final String text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Ingresa el número de documento.';
    }

    if (_tipoDocumento == 'DNI' && text.length != 8) {
      return 'El DNI debe tener 8 dígitos.';
    }

    if (_tipoDocumento == 'RUC' && text.length != 11) {
      return 'El RUC debe tener 11 dígitos.';
    }

    return null;
  }

  Future<void> _copyResult(DocumentLookupResultModel result) async {
    final String text =
        '''
${result.tipoDocumento}: ${result.numeroDocumento}
Nombre/Razón social: ${result.nombreORazonSocial}
Dirección: ${result.direccion}
Estado: ${result.estado}
Condición: ${result.condicion}
''';

    await Clipboard.setData(ClipboardData(text: text.trim()));

    _showMessage('Datos copiados al portapapeles.');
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
    final recentState = ref.watch(recentDocumentValidationsProvider);

    return Scaffold(
      appBar: AppBar(title: const BrandedAppBarTitle('Registro DNI/RUC')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: <Widget>[
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: <Widget>[
                      const Text(
                        'Validacion local de documento',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Revisa formato, guarda historial y permite completar datos manualmente.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          segments: const <ButtonSegment<String>>[
                            ButtonSegment<String>(
                              value: 'DNI',
                              icon: Icon(Icons.badge_outlined),
                              label: Text('DNI'),
                            ),
                            ButtonSegment<String>(
                              value: 'RUC',
                              icon: Icon(Icons.business_outlined),
                              label: Text('RUC'),
                            ),
                          ],
                          selected: <String>{_tipoDocumento},
                          onSelectionChanged: _isSearching
                              ? null
                              : (Set<String> values) {
                                  setState(() {
                                    _tipoDocumento = values.first;
                                    _documentController.clear();
                                    _lastResult = null;
                                  });
                                },
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _documentController,
                        validator: _validateDocument,
                        enabled: !_isSearching,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(
                            _tipoDocumento == 'DNI' ? 8 : 11,
                          ),
                        ],
                        decoration: InputDecoration(
                          labelText: _tipoDocumento == 'DNI'
                              ? 'Número de DNI'
                              : 'Número de RUC',
                          hintText: _tipoDocumento == 'DNI'
                              ? 'Ejemplo: 12345678'
                              : 'Ejemplo: 20123456789',
                          prefixIcon: const Icon(Icons.numbers_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _isSearching ? null : _search,
                        icon: _isSearching
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.search),
                        label: Text(_isSearching ? 'Validando...' : 'Validar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_lastResult != null) ...<Widget>[
              const SizedBox(height: 16),
              _LookupResultCard(
                result: _lastResult!,
                onCopy: _lastResult!.validado
                    ? () {
                        _copyResult(_lastResult!);
                      }
                    : null,
              ),
            ],
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: recentState.when(
                  data: (List<DocumentLookupResultModel> validations) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Últimas validaciones',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (validations.isEmpty)
                          const Text('Todavia no hay validaciones registradas.')
                        else
                          ...validations.take(8).map((
                            DocumentLookupResultModel validation,
                          ) {
                            return _ValidationHistoryTile(
                              validation: validation,
                            );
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
                    return Text('No se pudo cargar el historial: $error');
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LookupResultCard extends StatelessWidget {
  const _LookupResultCard({required this.result, required this.onCopy});

  final DocumentLookupResultModel result;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final Color statusColor = result.validado
        ? Colors.green.shade700
        : Theme.of(context).colorScheme.error;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  result.validado
                      ? Icons.verified_outlined
                      : Icons.error_outline,
                  color: statusColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    result.validado
                        ? 'Documento validado'
                        : 'Documento no validado',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('${result.tipoDocumento}: ${result.numeroDocumento}'),
            if (result.nombreORazonSocial.isNotEmpty)
              Text('Nombre/Razón social: ${result.nombreORazonSocial}'),
            if (result.direccion.isNotEmpty)
              Text('Dirección: ${result.direccion}'),
            if (result.estado.isNotEmpty)
              Text('Estado: ${AppFormatters.labelFromKey(result.estado)}'),
            if (result.condicion.isNotEmpty)
              Text(
                'Condición: ${AppFormatters.labelFromKey(result.condicion)}',
              ),
            const SizedBox(height: 8),
            Text(result.mensaje),
            if (onCopy != null) ...<Widget>[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onCopy,
                icon: const Icon(Icons.copy_outlined),
                label: const Text('Copiar datos'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ValidationHistoryTile extends StatelessWidget {
  const _ValidationHistoryTile({required this.validation});

  final DocumentLookupResultModel validation;

  String _formatDate(DateTime? date) {
    if (date == null) {
      return '-';
    }

    return DateFormat('dd/MM/yyyy hh:mm a').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            validation.validado
                ? Icons.check_circle_outline
                : Icons.cancel_outlined,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${validation.tipoDocumento} ${validation.numeroDocumento}\n'
              '${validation.nombreORazonSocial.isEmpty ? validation.mensaje : validation.nombreORazonSocial}\n'
              '${_formatDate(validation.fechaConsulta)}',
            ),
          ),
        ],
      ),
    );
  }
}
