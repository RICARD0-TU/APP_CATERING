import 'package:catering_app/core/utils/app_navigation.dart';
import 'package:catering_app/core/utils/route_estimator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

class EventMapPage extends StatefulWidget {
  const EventMapPage({required this.eventId, super.key});

  final String eventId;

  static const double companyLatitude = -12.0408;
  static const double companyLongitude = -75.2185;
  static const String companyAddress =
      'Las Quebradas N 129, El Tambo - Huancayo';

  @override
  State<EventMapPage> createState() => _EventMapPageState();
}

class _EventMapPageState extends State<EventMapPage> {
  Position? _currentPosition;
  bool _isLocating = false;

  String _readString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is String ? value : '';
  }

  double _readDouble(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is double) {
      return value;
    }

    if (value is int) {
      return value.toDouble();
    }

    if (value is num) {
      return value.toDouble();
    }

    return 0;
  }

  double _readLocationDouble(Map<String, dynamic> data, String key) {
    final Object? rawLocation = data['ubicacionGeo'];
    final Map<String, dynamic> location = rawLocation is Map
        ? Map<String, dynamic>.from(rawLocation)
        : <String, dynamic>{};

    final String nestedKey = key == 'latitud' ? 'lat' : 'lng';
    final double nestedValue = _readDouble(location, nestedKey);

    if (nestedValue != 0) {
      return nestedValue;
    }

    return _readDouble(data, key);
  }

  Future<void> _locateDevice() async {
    setState(() {
      _isLocating = true;
    });

    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _showMessage('Activa la ubicacion del dispositivo.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        _showMessage('Permiso de ubicacion denegado.');
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        _showMessage('Permiso denegado permanentemente. Activalo en ajustes.');
        return;
      }

      const LocationSettings settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      );
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: settings,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _currentPosition = position;
      });
      _showMessage('Ubicacion actual calculada dentro de la app.');
    } catch (error) {
      _showMessage('No se pudo obtener la ubicacion: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  Future<void> _copyCoordinates(double latitude, double longitude) async {
    await Clipboard.setData(
      ClipboardData(
        text: '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}',
      ),
    );

    _showMessage('Coordenadas copiadas.');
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
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            AppNavigation.backOrGo(context, '/events/${widget.eventId}');
          },
        ),
        title: const Text('Mapa interno'),
      ),
      body: widget.eventId.trim().isEmpty
          ? const Center(child: Text('No se encontro el evento solicitado.'))
          : FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: FirebaseFirestore.instance
                  .collection('eventos')
                  .doc(widget.eventId)
                  .get(),
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>>
                    snapshot,
                  ) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No se pudo cargar la ubicacion.\n${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData || !snapshot.data!.exists) {
                      return const Center(
                        child: Text('No se encontro informacion del evento.'),
                      );
                    }

                    final Map<String, dynamic> data =
                        snapshot.data!.data() ?? <String, dynamic>{};
                    final String clientName = _readString(
                      data,
                      'clienteNombre',
                    );
                    final String eventAddress = _readString(data, 'direccion');
                    final double latitude = _readLocationDouble(
                      data,
                      'latitud',
                    );
                    final double longitude = _readLocationDouble(
                      data,
                      'longitud',
                    );
                    final bool hasCoordinates = latitude != 0 && longitude != 0;
                    final RouteEstimate? companyEstimate = hasCoordinates
                        ? RouteEstimator.estimate(
                            originLatitude: EventMapPage.companyLatitude,
                            originLongitude: EventMapPage.companyLongitude,
                            destinationLatitude: latitude,
                            destinationLongitude: longitude,
                          )
                        : null;
                    final RouteEstimate? currentEstimate =
                        hasCoordinates && _currentPosition != null
                        ? RouteEstimator.estimate(
                            originLatitude: _currentPosition!.latitude,
                            originLongitude: _currentPosition!.longitude,
                            destinationLatitude: latitude,
                            destinationLongitude: longitude,
                          )
                        : null;

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      children: <Widget>[
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  clientName.isEmpty ? 'Evento' : clientName,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _InternalMapPreview(
                                  hasCoordinates: hasCoordinates,
                                  hasCurrentLocation: _currentPosition != null,
                                ),
                                const SizedBox(height: 16),
                                _MapInfoRow(
                                  icon: Icons.storefront_outlined,
                                  label: 'Origen base',
                                  value: EventMapPage.companyAddress,
                                ),
                                const SizedBox(height: 12),
                                _MapInfoRow(
                                  icon: Icons.location_on_outlined,
                                  label: 'Destino',
                                  value: eventAddress.isEmpty
                                      ? 'Direccion no registrada'
                                      : eventAddress,
                                ),
                                const SizedBox(height: 12),
                                _MapInfoRow(
                                  icon: Icons.pin_drop_outlined,
                                  label: 'Coordenadas del evento',
                                  value: hasCoordinates
                                      ? '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}'
                                      : 'Sin coordenadas registradas',
                                ),
                                if (companyEstimate != null) ...<Widget>[
                                  const SizedBox(height: 12),
                                  _MapInfoRow(
                                    icon: Icons.route_outlined,
                                    label: 'Desde la empresa',
                                    value:
                                        '${companyEstimate.distanceText} - ${companyEstimate.durationText}',
                                  ),
                                ],
                                if (currentEstimate != null) ...<Widget>[
                                  const SizedBox(height: 12),
                                  _MapInfoRow(
                                    icon: Icons.my_location_outlined,
                                    label: 'Desde tu ubicacion',
                                    value:
                                        '${currentEstimate.distanceText} - ${currentEstimate.durationText}',
                                  ),
                                ],
                                const SizedBox(height: 18),
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: hasCoordinates
                                            ? () {
                                                _copyCoordinates(
                                                  latitude,
                                                  longitude,
                                                );
                                              }
                                            : null,
                                        icon: const Icon(Icons.copy_outlined),
                                        label: const Text('Copiar'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed:
                                            _isLocating || !hasCoordinates
                                            ? null
                                            : _locateDevice,
                                        icon: _isLocating
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                            : const Icon(
                                                Icons.my_location_outlined,
                                              ),
                                        label: Text(
                                          _isLocating
                                              ? 'Calculando'
                                              : 'Mi ubicacion',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!hasCoordinates) ...<Widget>[
                          const SizedBox(height: 16),
                          const Card(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: EdgeInsets.all(18),
                              child: Text(
                                'Agrega latitud y longitud al evento para calcular distancia, tiempo y ubicacion interna.',
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
            ),
    );
  }
}

class _InternalMapPreview extends StatelessWidget {
  const _InternalMapPreview({
    required this.hasCoordinates,
    required this.hasCurrentLocation,
  });

  final bool hasCoordinates;
  final bool hasCurrentLocation;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Container(
      height: 190,
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.withValues(alpha: 0.22)),
      ),
      child: CustomPaint(
        painter: _InternalMapPainter(
          color: colors.primary,
          secondaryColor: colors.secondary,
          hasCoordinates: hasCoordinates,
          hasCurrentLocation: hasCurrentLocation,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _InternalMapPainter extends CustomPainter {
  const _InternalMapPainter({
    required this.color,
    required this.secondaryColor,
    required this.hasCoordinates,
    required this.hasCurrentLocation,
  });

  final Color color;
  final Color secondaryColor;
  final bool hasCoordinates;
  final bool hasCurrentLocation;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint gridPaint = Paint()
      ..color = color.withValues(alpha: 0.09)
      ..strokeWidth = 1;
    final Paint routePaint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final Paint companyPaint = Paint()..color = color;
    final Color missingDestinationColor = color.withValues(alpha: 0.45);
    final Paint destinationPaint = Paint()
      ..color = hasCoordinates ? secondaryColor : missingDestinationColor;
    final Paint currentPaint = Paint()..color = const Color(0xFF2563EB);

    for (double x = size.width / 6; x < size.width; x += size.width / 6) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = size.height / 5; y < size.height; y += size.height / 5) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final Offset start = Offset(size.width * 0.18, size.height * 0.72);
    final Offset end = Offset(size.width * 0.82, size.height * 0.30);
    final Offset current = Offset(size.width * 0.34, size.height * 0.38);
    final Path path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.18,
        size.width * 0.60,
        size.height * 0.86,
        end.dx,
        end.dy,
      );

    canvas.drawPath(path, routePaint);
    canvas.drawCircle(start, 11, companyPaint);
    canvas.drawCircle(end, hasCoordinates ? 12 : 9, destinationPaint);

    if (hasCurrentLocation) {
      canvas.drawCircle(current, 9, currentPaint);
      canvas.drawLine(current, end, routePaint..color = currentPaint.color);
      routePaint.color = color;
    }

    _paintLabel(canvas, 'Empresa', start + const Offset(-34, 20), color);
    _paintLabel(
      canvas,
      hasCoordinates ? 'Evento' : 'Sin coords',
      end + const Offset(-42, -34),
      destinationPaint.color,
    );
    if (hasCurrentLocation) {
      _paintLabel(
        canvas,
        'Tu',
        current + const Offset(-10, -28),
        currentPaint.color,
      );
    }
  }

  void _paintLabel(Canvas canvas, String text, Offset offset, Color color) {
    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _InternalMapPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.hasCoordinates != hasCoordinates ||
        oldDelegate.hasCurrentLocation != hasCurrentLocation;
  }
}

class _MapInfoRow extends StatelessWidget {
  const _MapInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(value),
            ],
          ),
        ),
      ],
    );
  }
}
