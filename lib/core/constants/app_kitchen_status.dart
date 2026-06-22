class AppKitchenStatus {
  AppKitchenStatus._();

  static const String asignado = 'asignado';
  static const String pendiente = 'pendiente';
  static const String miseEnPlace = 'mise_en_place';
  static const String produccion = 'produccion';
  static const String empacado = 'empacado';
  static const String listoParaDespacho = 'listo_para_despacho';

  static const List<String> values = <String>[
    asignado,
    pendiente,
    miseEnPlace,
    produccion,
    empacado,
    listoParaDespacho,
  ];
}
