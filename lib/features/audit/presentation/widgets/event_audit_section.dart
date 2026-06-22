import 'package:catering_app/features/audit/data/models/audit_log_model.dart';
import 'package:catering_app/features/audit/presentation/providers/audit_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class EventAuditSection extends ConsumerWidget {
  const EventAuditSection({required this.eventId, super.key});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auditState = ref.watch(eventAuditByEventProvider(eventId));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: auditState.when(
          data: (List<AuditLogModel> logs) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Auditoría del evento',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                if (logs.isEmpty)
                  const Text('Todavía no hay movimientos auditados.')
                else
                  ...logs.take(8).map((AuditLogModel log) {
                    return _AuditTile(log: log);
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
            return Text('No se pudo cargar auditoría: $error');
          },
        ),
      ),
    );
  }
}

class _AuditTile extends StatelessWidget {
  const _AuditTile({required this.log});

  final AuditLogModel log;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${log.modulo} · ${log.accion}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(log.descripcion),
          const SizedBox(height: 4),
          Text(
            'Usuario: ${log.usuarioId} · Fecha: ${_formatDate(log.fecha)}',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
