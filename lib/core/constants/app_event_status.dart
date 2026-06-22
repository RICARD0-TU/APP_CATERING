class AppEventStatus {
  AppEventStatus._();

  static const String cotizado = 'cotizado';
  static const String confirmado = 'confirmado';
  static const String enPreparacion = 'en_preparacion';
  static const String enRuta = 'en_ruta';
  static const String enEjecucion = 'en_ejecucion';
  static const String finalizado = 'finalizado';
  static const String cerrado = 'cerrado';
  static const String cancelado = 'cancelado';

  static const List<String> values = <String>[
    cotizado,
    confirmado,
    enPreparacion,
    enRuta,
    enEjecucion,
    finalizado,
    cerrado,
    cancelado,
  ];
}
