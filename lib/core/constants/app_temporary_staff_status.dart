class AppTemporaryStaffStatus {
  AppTemporaryStaffStatus._();

  static const String pendiente = 'pendiente';
  static const String verificado = 'verificado';
  static const String observado = 'observado';
  static const String bloqueado = 'bloqueado';
  static const String inactivo = 'inactivo';

  static const List<String> values = <String>[
    pendiente,
    verificado,
    observado,
    bloqueado,
    inactivo,
  ];
}
