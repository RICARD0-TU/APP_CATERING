class AppStaffEventStatus {
  AppStaffEventStatus._();

  static const String asignado = 'asignado';
  static const String confirmado = 'confirmado';
  static const String checkInRealizado = 'check_in_realizado';
  static const String checkOutRealizado = 'check_out_realizado';
  static const String ausente = 'ausente';
  static const String cancelado = 'cancelado';

  static const List<String> values = <String>[
    asignado,
    confirmado,
    checkInRealizado,
    checkOutRealizado,
    ausente,
    cancelado,
  ];
}
