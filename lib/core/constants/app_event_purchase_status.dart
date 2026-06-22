class AppEventPurchaseStatus {
  AppEventPurchaseStatus._();

  static const String registrado = 'registrado';
  static const String recibido = 'recibido';
  static const String observado = 'observado';
  static const String anulado = 'anulado';

  static const List<String> values = <String>[
    registrado,
    recibido,
    observado,
    anulado,
  ];
}
