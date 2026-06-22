import 'package:catering_app/features/reports/data/models/admin_report_summary_model.dart';
import 'package:catering_app/features/reports/presentation/providers/reports_providers.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class ReportsDashboardPage extends ConsumerWidget {
  const ReportsDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportState = ref.watch(adminReportSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle('Reportes administrativos'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () {
              ref.invalidate(adminReportSummaryProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: reportState.when(
          data: (AdminReportSummaryModel summary) {
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(adminReportSummaryProvider);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: <Widget>[
                  _MetricsSection(summary: summary),
                  const SizedBox(height: 16),
                  _StatusSection(
                    title: 'Eventos por estado',
                    emptyText: 'No hay eventos registrados.',
                    values: summary.eventStatusCounts,
                  ),
                  const SizedBox(height: 16),
                  _StatusSection(
                    title: 'Incidencias abiertas por tipo',
                    emptyText: 'No hay incidencias abiertas.',
                    values: summary.incidentTypeCounts,
                  ),
                  const SizedBox(height: 16),
                  _ProfitabilityRanking(items: summary.topEventProfitability),
                ],
              ),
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
                  'No se pudieron cargar los reportes.\n$error',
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

class _MetricsSection extends StatelessWidget {
  const _MetricsSection({required this.summary});

  final AdminReportSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _MetricCard(
          icon: Icons.event_note_outlined,
          title: 'Eventos',
          value: summary.totalEventos.toString(),
          subtitle:
              'Activos: ${summary.eventosActivos} · Cerrados: ${summary.eventosCerrados} · Este mes: ${summary.eventosEsteMes}',
        ),
        const SizedBox(height: 12),
        _MetricCard(
          icon: Icons.report_problem_outlined,
          title: 'Incidencias abiertas',
          value: summary.incidenciasAbiertas.toString(),
          subtitle: 'Inventario observado: ${summary.inventarioObservado}',
        ),
        const SizedBox(height: 12),
        _MetricCard(
          icon: Icons.business_center_outlined,
          title: 'Proveedores verificados',
          value:
              '${summary.proveedoresVerificados}/${summary.totalProveedores}',
          subtitle: 'Proveedores homologados para operación.',
        ),
        const SizedBox(height: 12),
        _MetricCard(
          icon: Icons.groups_outlined,
          title: 'Personal temporal verificado',
          value:
              '${summary.personalTemporalVerificado}/${summary.totalPersonalTemporal}',
          subtitle: 'Personal eventual con registro validado.',
        ),
        const SizedBox(height: 12),
        _MetricCard(
          icon: Icons.payments_outlined,
          title: 'Ingresos netos',
          value: _currency(summary.ingresoNeto),
          subtitle:
              'Ingresos: ${_currency(summary.totalIngresos)} · Devoluciones: ${_currency(summary.totalDevoluciones)}',
        ),
        const SizedBox(height: 12),
        _MetricCard(
          icon: Icons.trending_up,
          title: 'Utilidad estimada',
          value: _currency(summary.utilidadEstimada),
          subtitle:
              'Costos: ${_currency(summary.costoTotal)} · Margen: ${summary.margenGlobal.toStringAsFixed(2)}%',
        ),
      ],
    );
  }

  String _currency(num value) {
    return AppFormatters.currency(value);
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: <Widget>[
            CircleAvatar(child: Icon(icon)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusSection extends StatelessWidget {
  const _StatusSection({
    required this.title,
    required this.emptyText,
    required this.values,
  });

  final String title;
  final String emptyText;
  final Map<String, int> values;

  @override
  Widget build(BuildContext context) {
    final List<MapEntry<String, int>> entries = values.entries.toList()
      ..sort((MapEntry<String, int> first, MapEntry<String, int> second) {
        return second.value.compareTo(first.value);
      });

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
            if (entries.isEmpty)
              Text(emptyText)
            else
              ...entries.map((MapEntry<String, int> entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(AppFormatters.labelFromKey(entry.key)),
                      ),
                      Text(
                        entry.value.toString(),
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

class _ProfitabilityRanking extends StatelessWidget {
  const _ProfitabilityRanking({required this.items});

  final List<AdminReportEventProfitabilityItem> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Rentabilidad por evento',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Text('No hay eventos para mostrar.')
            else
              ...items.map((AdminReportEventProfitabilityItem item) {
                return _ProfitabilityTile(item: item);
              }),
          ],
        ),
      ),
    );
  }
}

class _ProfitabilityTile extends StatelessWidget {
  const _ProfitabilityTile({required this.item});

  final AdminReportEventProfitabilityItem item;

  String _currency(num value) {
    return AppFormatters.currency(value);
  }

  String _date(DateTime? value) {
    if (value == null) {
      return 'Sin fecha';
    }

    return DateFormat('dd/MM/yyyy').format(value);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            item.clienteNombre.isEmpty
                ? 'Evento sin cliente'
                : item.clienteNombre,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text('${item.tipoEvento} · ${_date(item.fechaEvento)}'),
          const SizedBox(height: 6),
          Text(
            'Ingreso neto: ${_currency(item.ingresoNeto)} · '
            'Costo: ${_currency(item.costoTotal)}',
          ),
          Text(
            'Utilidad: ${_currency(item.utilidad)} · '
            'Margen: ${item.margen.toStringAsFixed(2)}%',
          ),
        ],
      ),
    );
  }
}
