import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/checklists/data/models/checklist_item_model.dart';
import 'package:catering_app/features/checklists/presentation/providers/checklist_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ChecklistCreatePage extends ConsumerStatefulWidget {
  const ChecklistCreatePage({required this.eventId, super.key});

  final String eventId;

  @override
  ConsumerState<ChecklistCreatePage> createState() =>
      _ChecklistCreatePageState();
}

class _ChecklistCreatePageState extends ConsumerState<ChecklistCreatePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  String _rolAsignado = AppRoles.staff;
  String _etapa = 'montaje';
  String _prioridad = 'media';
  bool _obligatoria = true;
  bool _isSaving = false;

  static const List<String> _etapas = <String>[
    'planificacion',
    'cocina',
    'montaje',
    'servicio',
    'desmontaje',
    'cierre',
  ];

  static const List<String> _prioridades = <String>[
    'baja',
    'media',
    'alta',
    'critica',
  ];

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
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

    final ChecklistItemModel item = ChecklistItemModel(
      id: '',
      eventId: widget.eventId,
      titulo: _tituloController.text.trim(),
      descripcion: _descripcionController.text.trim(),
      rolAsignado: _rolAsignado,
      usuarioAsignadoId: '',
      etapa: _etapa,
      prioridad: _prioridad,
      estado: AppChecklistStatus.pendiente,
      obligatoria: _obligatoria,
      creadoPor: currentUser.uid,
      completadoPor: '',
      fechaCreacion: null,
      fechaActualizacion: null,
      fechaCompletado: null,
    );

    try {
      await ref.read(checklistRepositoryProvider).createChecklistItem(item);

      if (!mounted) {
        return;
      }

      _showMessage('Tarea creada correctamente.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/events/${widget.eventId}');
      }
    } catch (error) {
      _showMessage('No se pudo crear la tarea: $error');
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
    return Scaffold(
      appBar: AppBar(title: const Text('Crear tarea')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: <Widget>[
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: <Widget>[
                      TextFormField(
                        controller: _tituloController,
                        validator: _requiredText,
                        enabled: !_isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Título de la tarea',
                          prefixIcon: Icon(Icons.task_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descripcionController,
                        enabled: !_isSaving,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Descripción',
                          prefixIcon: Icon(Icons.notes_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _rolAsignado,
                        decoration: const InputDecoration(
                          labelText: 'Rol asignado',
                          prefixIcon: Icon(Icons.group_outlined),
                        ),
                        items:
                            <String>[
                              AppRoles.admin,
                              AppRoles.cocina,
                              AppRoles.staff,
                            ].map((String role) {
                              return DropdownMenuItem<String>(
                                value: role,
                                child: Text(AppFormatters.labelFromKey(role)),
                              );
                            }).toList(),
                        onChanged: _isSaving
                            ? null
                            : (String? value) {
                                if (value == null) {
                                  return;
                                }

                                setState(() {
                                  _rolAsignado = value;
                                });
                              },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _etapa,
                        decoration: const InputDecoration(
                          labelText: 'Etapa',
                          prefixIcon: Icon(Icons.timeline),
                        ),
                        items: _etapas.map((String etapa) {
                          return DropdownMenuItem<String>(
                            value: etapa,
                            child: Text(AppFormatters.labelFromKey(etapa)),
                          );
                        }).toList(),
                        onChanged: _isSaving
                            ? null
                            : (String? value) {
                                if (value == null) {
                                  return;
                                }

                                setState(() {
                                  _etapa = value;
                                });
                              },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _prioridad,
                        decoration: const InputDecoration(
                          labelText: 'Prioridad',
                          prefixIcon: Icon(Icons.priority_high),
                        ),
                        items: _prioridades.map((String prioridad) {
                          return DropdownMenuItem<String>(
                            value: prioridad,
                            child: Text(AppFormatters.labelFromKey(prioridad)),
                          );
                        }).toList(),
                        onChanged: _isSaving
                            ? null
                            : (String? value) {
                                if (value == null) {
                                  return;
                                }

                                setState(() {
                                  _prioridad = value;
                                });
                              },
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        value: _obligatoria,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tarea obligatoria'),
                        subtitle: const Text(
                          'Más adelante se usará para impedir cerrar eventos con tareas críticas pendientes.',
                        ),
                        onChanged: _isSaving
                            ? null
                            : (bool value) {
                                setState(() {
                                  _obligatoria = value;
                                });
                              },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_isSaving ? 'Guardando...' : 'Guardar tarea'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
