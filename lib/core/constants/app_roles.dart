class AppRoles {
  AppRoles._();

  static const String admin = 'admin';
  static const String cocina = 'cocina';
  static const String staff = 'staff';

  static const List<String> pmv1Roles = <String>[admin, cocina, staff];

  static const List<String> allRoles = pmv1Roles;

  static String normalize(String role) {
    final String value = role.trim().toLowerCase();

    if (value == 'staf' || value == 'mozo' || value == 'empleado') {
      return staff;
    }

    if (value == 'kitchen' || value == 'chef' || value == 'cocinero') {
      return cocina;
    }

    if (value == 'administrador') {
      return admin;
    }

    return value;
  }

  static bool isPmv1Role(String role) {
    return pmv1Roles.contains(normalize(role));
  }
}
