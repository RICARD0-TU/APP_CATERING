class AppChecklistStatus {
  AppChecklistStatus._();

  static const String pendiente = 'pendiente';
  static const String enProceso = 'en_proceso';
  static const String completada = 'completada';
  static const String observada = 'observada';
  static const String bloqueada = 'bloqueada';
  static const String omitidaAutorizada = 'omitida_autorizada';

  static const List<String> values = <String>[
    pendiente,
    enProceso,
    completada,
    observada,
    bloqueada,
    omitidaAutorizada,
  ];
}
