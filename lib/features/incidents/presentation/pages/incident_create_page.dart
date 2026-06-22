import 'dart:io';

import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/incidents/data/models/incident_model.dart';
import 'package:catering_app/features/incidents/presentation/providers/incidents_providers.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class IncidentCreatePage extends ConsumerStatefulWidget {
  const IncidentCreatePage({
    required this.eventId,
    required this.reporterRole,
    required this.returnRoute,
    super.key,
  });

  final String eventId;
  final String reporterRole;
  final String returnRoute;

  @override
  ConsumerState<IncidentCreatePage> createState() => _IncidentCreatePageState();
}

class _IncidentCreatePageState extends ConsumerState<IncidentCreatePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _descripcionController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  String _tipo = 'logistica';
  String _prioridad = 'media';
  bool _isSaving = false;
  bool _isGettingLocation = false;
  bool _isPickingImage = false;

  double? _latitud;
  double? _longitud;
  String? _fotoLocalPath;

  static const List<String> _tipos = <String>[
    'retraso',
    'faltante',
    'calidad',
    'cliente',
    'seguridad',
    'logistica',
    'cocina',
    'staff',
    'otro',
  ];

  static const List<String> _prioridades = <String>[
    'baja',
    'media',
    'alta',
    'critica',
  ];

  @override
  void dispose() {
    _descripcionController.dispose();
    super.dispose();
  }

  Future<Position?> _getCurrentPosition() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      _showMessage('Activa la ubicación del dispositivo.');
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      _showMessage('Permiso de ubicación denegado.');
      return null;
    }

    if (permission == LocationPermission.deniedForever) {
      _showMessage(
        'Permiso de ubicación denegado permanentemente. Actívalo desde ajustes.',
      );
      return null;
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  Future<void> _captureLocation() async {
    setState(() {
      _isGettingLocation = true;
    });

    try {
      final Position? position = await _getCurrentPosition();

      if (position == null) {
        return;
      }

      setState(() {
        _latitud = position.latitude;
        _longitud = position.longitude;
      });

      _showMessage('Ubicación agregada a la incidencia.');
    } catch (error) {
      _showMessage('No se pudo obtener la ubicación: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isGettingLocation = false;
        });
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _isPickingImage = true;
    });

    try {
      final XFile? pickedImage = await _imagePicker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1600,
      );

      if (pickedImage == null) {
        return;
      }

      final Directory appDirectory = await getApplicationDocumentsDirectory();
      final Directory incidentsDirectory = Directory(
        path.join(appDirectory.path, 'incidentes'),
      );

      if (!incidentsDirectory.existsSync()) {
        incidentsDirectory.createSync(recursive: true);
      }

      final String extension = path.extension(pickedImage.path);
      final String fileName = '${const Uuid().v4()}$extension';
      final String newPath = path.join(incidentsDirectory.path, fileName);

      await File(pickedImage.path).copy(newPath);

      setState(() {
        _fotoLocalPath = newPath;
      });

      _showMessage('Foto agregada a la incidencia.');
    } catch (error) {
      _showMessage('No se pudo agregar la foto: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isPickingImage = false;
        });
      }
    }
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

    try {
      final AppUserModel? appUser = await ref
          .read(usersRepositoryProvider)
          .getUserByUid(currentUser.uid);

      final String reporterName =
          appUser?.nombreCompleto ?? currentUser.email ?? 'Usuario';

      final bool hasLocalPhoto =
          _fotoLocalPath != null && _fotoLocalPath!.trim().isNotEmpty;

      final IncidentModel incident = IncidentModel(
        id: '',
        eventId: widget.eventId,
        tipo: _tipo,
        descripcion: _descripcionController.text.trim(),
        prioridad: _prioridad,
        estado: AppIncidentStatus.reportado,
        rolReporta: widget.reporterRole,
        reportadoPorId: currentUser.uid,
        reportadoPorNombre: reporterName,
        latitud: _latitud,
        longitud: _longitud,
        fotoLocalPath: _fotoLocalPath,
        fotoUrl: null,
        pendienteSubida: hasLocalPhoto,
        resueltoPorId: '',
        fechaReporte: null,
        fechaActualizacion: null,
        fechaResolucion: null,
      );

      await ref.read(incidentsRepositoryProvider).createIncident(incident);

      if (!mounted) {
        return;
      }

      _showMessage('Incidencia reportada correctamente.');

      final String destination = widget.returnRoute.trim().isEmpty
          ? '/events/${widget.eventId}'
          : Uri.decodeComponent(widget.returnRoute);

      if (context.canPop()) {
        context.pop();
      } else {
        context.go(destination);
      }
    } catch (error) {
      _showMessage('No se pudo reportar la incidencia: $error');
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
    final bool hasLocation = _latitud != null && _longitud != null;
    final bool hasPhoto =
        _fotoLocalPath != null && _fotoLocalPath!.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Reportar incidencia')),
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
                      DropdownButtonFormField<String>(
                        initialValue: _tipo,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de incidencia',
                          prefixIcon: Icon(Icons.category_outlined),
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
                      TextFormField(
                        controller: _descripcionController,
                        validator: _requiredText,
                        enabled: !_isSaving,
                        minLines: 4,
                        maxLines: 7,
                        decoration: const InputDecoration(
                          labelText: 'Descripción de la incidencia',
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _isSaving || _isGettingLocation
                            ? null
                            : _captureLocation,
                        icon: _isGettingLocation
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location),
                        label: Text(
                          hasLocation
                              ? 'Ubicación agregada'
                              : 'Agregar ubicación actual',
                        ),
                      ),
                      if (hasLocation) ...<Widget>[
                        const SizedBox(height: 8),
                        Text('Latitud: $_latitud'),
                        Text('Longitud: $_longitud'),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isSaving || _isPickingImage
                                  ? null
                                  : () {
                                      _pickImage(ImageSource.camera);
                                    },
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: const Text('Cámara'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isSaving || _isPickingImage
                                  ? null
                                  : () {
                                      _pickImage(ImageSource.gallery);
                                    },
                              icon: const Icon(Icons.photo_library_outlined),
                              label: const Text('Galería'),
                            ),
                          ),
                        ],
                      ),
                      if (_isPickingImage) ...<Widget>[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(),
                      ],
                      if (hasPhoto) ...<Widget>[
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(
                            File(_fotoLocalPath!),
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'La foto quedará asociada a la incidencia en este dispositivo.',
                          textAlign: TextAlign.center,
                        ),
                      ],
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
                    : const Icon(Icons.report_problem_outlined),
                label: Text(_isSaving ? 'Guardando...' : 'Reportar incidencia'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
