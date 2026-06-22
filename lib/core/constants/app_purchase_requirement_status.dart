class AppPurchaseRequirementStatus {
  AppPurchaseRequirementStatus._();

  static const String pendienteCompra = 'pendiente_compra';
  static const String comprado = 'comprado';
  static const String recibido = 'recibido';
  static const String usadoProduccion = 'usado_en_produccion';
  static const String sobrante = 'sobrante';
  static const String merma = 'merma';
  static const String cancelado = 'cancelado';

  static const List<String> values = <String>[
    pendienteCompra,
    comprado,
    recibido,
    usadoProduccion,
    sobrante,
    merma,
    cancelado,
  ];
}
