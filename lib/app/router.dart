import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/pages/login_page.dart';
import 'package:catering_app/features/auth/presentation/pages/role_dashboard_page.dart';
import 'package:catering_app/features/auth/presentation/pages/splash_page.dart';
import 'package:catering_app/features/checklists/presentation/pages/checklist_create_page.dart';
import 'package:catering_app/features/closure/presentation/pages/event_closure_page.dart';
import 'package:catering_app/features/costs/presentation/pages/event_cost_form_page.dart';
import 'package:catering_app/features/documents/presentation/pages/document_lookup_page.dart';
import 'package:catering_app/features/events/presentation/pages/event_detail_page.dart';
import 'package:catering_app/features/events/presentation/pages/event_map_page.dart';
import 'package:catering_app/features/events/presentation/pages/event_edit_page.dart';
import 'package:catering_app/features/events/presentation/pages/event_form_page.dart';
import 'package:catering_app/features/events/presentation/pages/events_list_page.dart';
import 'package:catering_app/features/incidents/presentation/pages/incident_create_page.dart';
import 'package:catering_app/features/inventory/presentation/pages/event_inventory_form_page.dart';
import 'package:catering_app/features/kitchen/presentation/pages/assign_kitchen_page.dart';
import 'package:catering_app/features/kitchen/presentation/pages/kitchen_assignments_page.dart';
import 'package:catering_app/features/logistics/presentation/pages/event_logistics_form_page.dart';
import 'package:catering_app/features/payments/presentation/pages/event_payment_create_page.dart';
import 'package:catering_app/features/profile/presentation/pages/profile_page.dart';
import 'package:catering_app/features/quotes/presentation/pages/quick_quote_page.dart';
import 'package:catering_app/features/reports/presentation/pages/reports_dashboard_page.dart';
import 'package:catering_app/features/sensors/presentation/pages/mobile_sensors_page.dart';
import 'package:catering_app/features/menu_planning/presentation/pages/menu_planning_page.dart';
import 'package:catering_app/features/menu_planning/presentation/pages/menu_form_page.dart';
import 'package:catering_app/features/menu_planning/presentation/pages/supply_form_page.dart';
import 'package:catering_app/features/menu_planning/presentation/pages/recipe_form_page.dart';
import 'package:catering_app/features/purchase_requirements/presentation/pages/event_menu_requirements_page.dart';
import 'package:catering_app/features/purchases/presentation/pages/event_purchases_page.dart';
import 'package:catering_app/features/purchases/presentation/pages/event_purchase_form_page.dart';
import 'package:catering_app/features/staff/presentation/pages/assign_staff_page.dart';
import 'package:catering_app/features/staff/presentation/pages/staff_assignments_page.dart';
import 'package:catering_app/features/suppliers/presentation/pages/supplier_form_page.dart';
import 'package:catering_app/features/suppliers/presentation/pages/suppliers_list_page.dart';
import 'package:catering_app/features/temporary_staff/presentation/pages/temporary_staff_form_page.dart';
import 'package:catering_app/features/temporary_staff/presentation/pages/temporary_staff_list_page.dart';
import 'package:catering_app/features/users/presentation/pages/user_form_page.dart';
import 'package:catering_app/features/users/presentation/pages/users_list_page.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: <RouteBase>[
    GoRoute(
      path: AppRoutes.splash,
      name: 'splash',
      builder: (context, state) {
        return const SplashPage();
      },
    ),
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      builder: (context, state) {
        return LoginPage(initialMessage: state.uri.queryParameters['message']);
      },
    ),
    GoRoute(
      path: AppRoutes.adminDashboard,
      name: 'admin-dashboard',
      builder: (context, state) {
        return const RoleDashboardPage(role: AppRoles.admin);
      },
    ),
    GoRoute(
      path: AppRoutes.kitchenDashboard,
      name: 'kitchen-dashboard',
      builder: (context, state) {
        return const RoleDashboardPage(role: AppRoles.cocina);
      },
    ),
    GoRoute(
      path: AppRoutes.staffDashboard,
      name: 'staff-dashboard',
      builder: (context, state) {
        return const RoleDashboardPage(role: AppRoles.staff);
      },
    ),
    GoRoute(
      path: AppRoutes.reports,
      name: 'reports',
      builder: (context, state) {
        return const ReportsDashboardPage();
      },
    ),
    GoRoute(
      path: AppRoutes.mobileSensors,
      name: 'mobile-sensors',
      builder: (context, state) {
        return const MobileSensorsPage();
      },
    ),
    GoRoute(
      path: AppRoutes.profile,
      name: 'profile',
      builder: (context, state) {
        return const ProfilePage();
      },
    ),
    GoRoute(
      path: AppRoutes.quickQuote,
      name: 'quick-quote',
      builder: (context, state) {
        return const QuickQuotePage();
      },
    ),
    GoRoute(
      path: AppRoutes.menuPlanning,
      name: 'menu-planning',
      builder: (context, state) {
        return const MenuPlanningPage();
      },
    ),
    GoRoute(
      path: AppRoutes.menuCreate,
      name: 'menu-create',
      builder: (context, state) {
        return const MenuFormPage();
      },
    ),
    GoRoute(
      path: AppRoutes.menuEdit,
      name: 'menu-edit',
      builder: (context, state) {
        final String menuId = state.pathParameters['menuId'] ?? '';

        return MenuFormPage(menuId: menuId);
      },
    ),
    GoRoute(
      path: AppRoutes.supplyCreate,
      name: 'supply-create',
      builder: (context, state) {
        return const SupplyFormPage();
      },
    ),
    GoRoute(
      path: AppRoutes.supplyEdit,
      name: 'supply-edit',
      builder: (context, state) {
        final String supplyId = state.pathParameters['supplyId'] ?? '';

        return SupplyFormPage(supplyId: supplyId);
      },
    ),
    GoRoute(
      path: AppRoutes.recipeCreate,
      name: 'recipe-create',
      builder: (context, state) {
        return const RecipeFormPage();
      },
    ),
    GoRoute(
      path: AppRoutes.recipeEdit,
      name: 'recipe-edit',
      builder: (context, state) {
        final String recipeId = state.pathParameters['recipeId'] ?? '';

        return RecipeFormPage(recipeId: recipeId);
      },
    ),
    GoRoute(
      path: AppRoutes.documentLookup,
      name: 'document-lookup',
      builder: (context, state) {
        return const DocumentLookupPage();
      },
    ),
    GoRoute(
      path: AppRoutes.users,
      name: 'users',
      builder: (context, state) {
        return const UsersListPage();
      },
    ),
    GoRoute(
      path: AppRoutes.userCreate,
      name: 'user-create',
      builder: (context, state) {
        return const UserFormPage();
      },
    ),
    GoRoute(
      path: AppRoutes.suppliers,
      name: 'suppliers',
      builder: (context, state) {
        return const SuppliersListPage();
      },
    ),
    GoRoute(
      path: AppRoutes.supplierCreate,
      name: 'supplier-create',
      builder: (context, state) {
        return const SupplierFormPage();
      },
    ),
    GoRoute(
      path: AppRoutes.supplierEdit,
      name: 'supplier-edit',
      builder: (context, state) {
        final String supplierId = state.pathParameters['supplierId'] ?? '';

        return SupplierFormPage(supplierId: supplierId);
      },
    ),
    GoRoute(
      path: AppRoutes.temporaryStaff,
      name: 'temporary-staff',
      builder: (context, state) {
        return const TemporaryStaffListPage();
      },
    ),
    GoRoute(
      path: AppRoutes.temporaryStaffCreate,
      name: 'temporary-staff-create',
      builder: (context, state) {
        return const TemporaryStaffFormPage();
      },
    ),
    GoRoute(
      path: AppRoutes.temporaryStaffEdit,
      name: 'temporary-staff-edit',
      builder: (context, state) {
        final String staffId = state.pathParameters['staffId'] ?? '';

        return TemporaryStaffFormPage(staffId: staffId);
      },
    ),
    GoRoute(
      path: AppRoutes.staffAssignments,
      name: 'staff-assignments',
      builder: (context, state) {
        return const StaffAssignmentsPage();
      },
    ),
    GoRoute(
      path: AppRoutes.kitchenAssignments,
      name: 'kitchen-assignments',
      builder: (context, state) {
        return const KitchenAssignmentsPage();
      },
    ),
    GoRoute(
      path: AppRoutes.events,
      name: 'events',
      builder: (context, state) {
        return const EventsListPage();
      },
    ),
    GoRoute(
      path: AppRoutes.eventCreate,
      name: 'event-create',
      builder: (context, state) {
        return const EventFormPage();
      },
    ),
    GoRoute(
      path: AppRoutes.eventEdit,
      name: 'event-edit',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventEditPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventPurchases,
      name: 'event-purchases',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventPurchasesPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventPurchaseCreate,
      name: 'event-purchase-create',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventPurchaseFormPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventMap,
      name: 'event-map',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventMapPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventMenuRequirements,
      name: 'event-menu-requirements',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventMenuRequirementsPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventClosure,
      name: 'event-closure',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventClosurePage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventStaffAssign,
      name: 'event-staff-assign',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return AssignStaffPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventKitchenAssign,
      name: 'event-kitchen-assign',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return AssignKitchenPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventLogisticsEdit,
      name: 'event-logistics-edit',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventLogisticsFormPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventInventoryCreate,
      name: 'event-inventory-create',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventInventoryFormPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventInventoryEdit,
      name: 'event-inventory-edit',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';
        final String itemId = state.pathParameters['itemId'] ?? '';

        return EventInventoryFormPage(eventId: eventId, itemId: itemId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventPaymentCreate,
      name: 'event-payment-create',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventPaymentCreatePage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventCostCreate,
      name: 'event-cost-create',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventCostFormPage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventCostEdit,
      name: 'event-cost-edit',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';
        final String costId = state.pathParameters['costId'] ?? '';

        return EventCostFormPage(eventId: eventId, costId: costId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventChecklistCreate,
      name: 'event-checklist-create',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return ChecklistCreatePage(eventId: eventId);
      },
    ),
    GoRoute(
      path: AppRoutes.eventIncidentCreate,
      name: 'event-incident-create',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';
        final String reporterRole =
            state.uri.queryParameters['rolReporta'] ?? AppRoles.admin;
        final String returnRoute = state.uri.queryParameters['returnTo'] ?? '';

        return IncidentCreatePage(
          eventId: eventId,
          reporterRole: reporterRole,
          returnRoute: returnRoute,
        );
      },
    ),
    GoRoute(
      path: AppRoutes.eventDetail,
      name: 'event-detail',
      builder: (context, state) {
        final String eventId = state.pathParameters['eventId'] ?? '';

        return EventDetailPage(eventId: eventId);
      },
    ),
  ],
);
