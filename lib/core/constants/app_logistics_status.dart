class AppLogisticsStatus {
  AppLogisticsStatus._();

  static const String pendiente = 'pendiente';
  static const String cargando = 'cargando';
  static const String enRuta = 'en_ruta';
  static const String entregado = 'entregado';
  static const String retornando = 'retornando';
  static const String finalizado = 'finalizado';

  static const List<String> values = <String>[
    pendiente,
    cargando,
    enRuta,
    entregado,
    retornando,
    finalizado,
  ];
}
