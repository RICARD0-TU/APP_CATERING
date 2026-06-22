class AppPaymentStatus {
  AppPaymentStatus._();

  static const String pendiente = 'pendiente';
  static const String registrado = 'registrado';
  static const String confirmado = 'confirmado';
  static const String anulado = 'anulado';

  static const List<String> values = <String>[
    pendiente,
    registrado,
    confirmado,
    anulado,
  ];
}
