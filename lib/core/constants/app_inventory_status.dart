class AppInventoryStatus {
  AppInventoryStatus._();

  static const String pendiente = 'pendiente';
  static const String cargado = 'cargado';
  static const String parcial = 'parcial';
  static const String faltante = 'faltante';
  static const String retornado = 'retornado';
  static const String perdido = 'perdido';

  static const List<String> values = <String>[
    pendiente,
    cargado,
    parcial,
    faltante,
    retornado,
    perdido,
  ];
}
