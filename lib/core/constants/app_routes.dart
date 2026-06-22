class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';

  static const String adminDashboard = '/admin';
  static const String kitchenDashboard = '/kitchen';
  static const String staffDashboard = '/staff';

  static const String reports = '/reports';

  static const String mobileSensors = '/mobile-sensors';

  static const String documentLookup = '/documents/lookup';

  static const String users = '/users';
  static const String userCreate = '/users/create';

  static const String quickQuote = '/quick-quote';

  static const String suppliers = '/suppliers';
  static const String supplierCreate = '/suppliers/create';
  static const String supplierEdit = '/suppliers/:supplierId/edit';

  static const String temporaryStaff = '/temporary-staff';
  static const String temporaryStaffCreate = '/temporary-staff/create';
  static const String temporaryStaffEdit = '/temporary-staff/:staffId/edit';

  static const String menuPlanning = '/menu-planning';
  static const String menuCreate = '/menu-planning/menus/create';
  static const String menuEdit = '/menu-planning/menus/:menuId/edit';
  static const String supplyCreate = '/menu-planning/supplies/create';
  static const String supplyEdit = '/menu-planning/supplies/:supplyId/edit';
  static const String recipeCreate = '/menu-planning/recipes/create';
  static const String recipeEdit = '/menu-planning/recipes/:recipeId/edit';

  static const String events = '/events';
  static const String eventCreate = '/events/create';
  static const String eventEdit = '/events/:eventId/edit';
  static const String eventDetail = '/events/:eventId';
  static const String eventClosure = '/events/:eventId/closure';

  static const String eventMenuRequirements =
      '/events/:eventId/menu-requirements';

  static const String eventPurchases = '/events/:eventId/purchases';

  static const String eventPurchaseCreate = '/events/:eventId/purchases/create';

  static const String eventConsumption = '/events/:eventId/consumption';

  static const String eventMap = '/events/:eventId/map';

  static const String eventStaffAssign = '/events/:eventId/staff/assign';
  static const String eventKitchenAssign = '/events/:eventId/kitchen/assign';
  static const String eventLogisticsEdit = '/events/:eventId/logistics/edit';

  static const String eventInventoryCreate =
      '/events/:eventId/inventory/create';

  static const String eventInventoryEdit =
      '/events/:eventId/inventory/:itemId/edit';

  static const String eventPaymentCreate = '/events/:eventId/payments/create';

  static const String eventCostCreate = '/events/:eventId/costs/create';

  static const String eventCostEdit = '/events/:eventId/costs/:costId/edit';

  static const String eventChecklistCreate =
      '/events/:eventId/checklist/create';

  static const String eventIncidentCreate = '/events/:eventId/incidents/create';

  static const String staffAssignments = '/staff/events';
  static const String kitchenAssignments = '/kitchen/events';

  static const String profile = '/profile';
}
