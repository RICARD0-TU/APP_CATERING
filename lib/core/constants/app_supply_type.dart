class AppSupplyType {
  AppSupplyType._();

  static const String perecible = 'perecible';
  static const String noPerecible = 'no_perecible';
  static const String descartable = 'descartable';
  static const String bebida = 'bebida';
  static const String equipo = 'equipo_reutilizable';
  static const String alquiler = 'alquiler_externo';
  static const String servicio = 'servicio_externo';

  static const List<String> values = <String>[
    perecible,
    noPerecible,
    descartable,
    bebida,
    equipo,
    alquiler,
    servicio,
  ];
}
