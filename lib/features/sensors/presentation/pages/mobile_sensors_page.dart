import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

class MobileSensorsPage extends StatefulWidget {
  const MobileSensorsPage({super.key});

  @override
  State<MobileSensorsPage> createState() => _MobileSensorsPageState();
}

class _MobileSensorsPageState extends State<MobileSensorsPage> {
  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];

  String _accelerometer = 'Esperando datos del acelerometro...';
  String _gyroscope = 'Esperando datos del giroscopio...';
  String _magnetometer = 'Esperando datos del magnetometro...';
  String _userAccelerometer = 'Esperando datos de User Accel...';

  @override
  void initState() {
    super.initState();

    _subscriptions.add(
      accelerometerEventStream().listen((AccelerometerEvent event) {
        if (!mounted) {
          return;
        }

        setState(() {
          _accelerometer = _formatValues(event.x, event.y, event.z);
        });
      }),
    );

    _subscriptions.add(
      gyroscopeEventStream().listen((GyroscopeEvent event) {
        if (!mounted) {
          return;
        }

        setState(() {
          _gyroscope = _formatValues(event.x, event.y, event.z);
        });
      }),
    );

    _subscriptions.add(
      magnetometerEventStream().listen((MagnetometerEvent event) {
        if (!mounted) {
          return;
        }

        setState(() {
          _magnetometer = _formatValues(event.x, event.y, event.z);
        });
      }),
    );

    _subscriptions.add(
      userAccelerometerEventStream().listen((UserAccelerometerEvent event) {
        if (!mounted) {
          return;
        }

        setState(() {
          _userAccelerometer = _formatValues(event.x, event.y, event.z);
        });
      }),
    );
  }

  @override
  void dispose() {
    for (final StreamSubscription<dynamic> subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  String _formatValues(double x, double y, double z) {
    return 'X: ${x.toStringAsFixed(2)}\n'
        'Y: ${y.toStringAsFixed(2)}\n'
        'Z: ${z.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sensores del movil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: <Widget>[
            _SensorCard(
              icon: Icons.speed_outlined,
              title: 'Acelerometro',
              subtitle: 'Movimiento total del dispositivo',
              value: _accelerometer,
            ),
            const SizedBox(height: 12),
            _SensorCard(
              icon: Icons.screen_rotation_outlined,
              title: 'Giroscopio',
              subtitle: 'Rotacion del dispositivo',
              value: _gyroscope,
            ),
            const SizedBox(height: 12),
            _SensorCard(
              icon: Icons.explore_outlined,
              title: 'Magnetometro',
              subtitle: 'Campo magnetico detectado',
              value: _magnetometer,
            ),
            const SizedBox(height: 12),
            _SensorCard(
              icon: Icons.vibration_outlined,
              title: 'User Accel',
              subtitle: 'Aceleracion sin gravedad',
              value: _userAccelerometer,
            ),
          ],
        ),
      ),
    );
  }
}

class _SensorCard extends StatelessWidget {
  const _SensorCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: colors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle),
                  const SizedBox(height: 12),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
