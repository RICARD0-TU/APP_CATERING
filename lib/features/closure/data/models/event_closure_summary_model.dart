class EventClosureSummaryModel {
  const EventClosureSummaryModel({
    required this.eventId,
    required this.totalTareas,
    required this.tareasCompletadas,
    required this.tareasCriticasPendientes,
    required this.incidenciasAbiertas,
    required this.inventarioObservado,
    required this.totalPagosRegistrado,
    required this.totalPagosConfirmado,
    required this.totalDevoluciones,
    required this.netoPagos,
  });

  final String eventId;
  final int totalTareas;
  final int tareasCompletadas;
  final int tareasCriticasPendientes;
  final int incidenciasAbiertas;
  final int inventarioObservado;
  final num totalPagosRegistrado;
  final num totalPagosConfirmado;
  final num totalDevoluciones;
  final num netoPagos;

  bool get canClose {
    return tareasCriticasPendientes == 0 && incidenciasAbiertas == 0;
  }

  String get bloqueoPrincipal {
    if (canClose) {
      return 'El evento está listo para cierre operativo.';
    }

    final List<String> motivos = <String>[];

    if (tareasCriticasPendientes > 0) {
      motivos.add('$tareasCriticasPendientes tarea(s) crítica(s) pendiente(s)');
    }

    if (incidenciasAbiertas > 0) {
      motivos.add('$incidenciasAbiertas incidencia(s) abierta(s)');
    }

    return 'No se puede cerrar: ${motivos.join(' y ')}.';
  }
}
