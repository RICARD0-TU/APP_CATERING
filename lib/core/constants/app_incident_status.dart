class AppIncidentStatus {
  AppIncidentStatus._();

  static const String reportado = 'reportado';
  static const String revisado = 'revisado';
  static const String resuelto = 'resuelto';
  static const String rechazado = 'rechazado';
  static const String cargadoAlCosto = 'cargado_al_costo';

  static const List<String> values = <String>[
    reportado,
    revisado,
    resuelto,
    rechazado,
    cargadoAlCosto,
  ];
}
