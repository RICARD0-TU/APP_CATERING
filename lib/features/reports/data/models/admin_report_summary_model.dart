class AdminReportSummaryModel {
  const AdminReportSummaryModel({
    required this.totalEventos,
    required this.eventosEsteMes,
    required this.eventosActivos,
    required this.eventosCerrados,
    required this.incidenciasAbiertas,
    required this.inventarioObservado,
    required this.totalProveedores,
    required this.proveedoresVerificados,
    required this.totalPersonalTemporal,
    required this.personalTemporalVerificado,
    required this.totalIngresos,
    required this.totalDevoluciones,
    required this.ingresoNeto,
    required this.pagosConfirmados,
    required this.costoTotal,
    required this.utilidadEstimada,
    required this.margenGlobal,
    required this.eventStatusCounts,
    required this.incidentTypeCounts,
    required this.topEventProfitability,
  });

  final int totalEventos;
  final int eventosEsteMes;
  final int eventosActivos;
  final int eventosCerrados;
  final int incidenciasAbiertas;
  final int inventarioObservado;

  final int totalProveedores;
  final int proveedoresVerificados;

  final int totalPersonalTemporal;
  final int personalTemporalVerificado;

  final num totalIngresos;
  final num totalDevoluciones;
  final num ingresoNeto;
  final num pagosConfirmados;
  final num costoTotal;
  final num utilidadEstimada;
  final num margenGlobal;

  final Map<String, int> eventStatusCounts;
  final Map<String, int> incidentTypeCounts;

  final List<AdminReportEventProfitabilityItem> topEventProfitability;
}

class AdminReportEventProfitabilityItem {
  const AdminReportEventProfitabilityItem({
    required this.eventId,
    required this.clienteNombre,
    required this.tipoEvento,
    required this.fechaEvento,
    required this.ingresoNeto,
    required this.costoTotal,
    required this.utilidad,
    required this.margen,
  });

  final String eventId;
  final String clienteNombre;
  final String tipoEvento;
  final DateTime? fechaEvento;
  final num ingresoNeto;
  final num costoTotal;
  final num utilidad;
  final num margen;
}
