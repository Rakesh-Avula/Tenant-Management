import 'package:go_router/go_router.dart';
import 'package:tennent_management/tenant/tenent_login_screen.dart';
import 'package:tennent_management/admin/admin_dashboard.dart';
import 'package:tennent_management/admin/admin_login.dart';
import 'package:tennent_management/owner/add_flats.dart';
import 'package:tennent_management/owner/add_house.dart';
import 'package:tennent_management/owner/assign_tenent.dart';
import 'package:tennent_management/owner/complaint_screen.dart';
import 'package:tennent_management/login.dart';
import 'package:tennent_management/owner/edit_house_screen.dart';
import 'package:tennent_management/owner/edit_flat_screen.dart';
import 'package:tennent_management/owner/manage_flats_screen.dart';
import 'package:tennent_management/owner/manage_payments_screen.dart';
import 'package:tennent_management/owner/manage_tenents_screen.dart';
import 'package:tennent_management/owner/owner_dashboard.dart';
import 'package:tennent_management/owner/owner_profile_screen.dart';
import 'package:tennent_management/owner/owner_signup_screen.dart';
import 'package:tennent_management/owner/view_flats_screen.dart';
import 'package:tennent_management/owner/manage_houses.dart';
import 'package:tennent_management/owner/request_payment_screen.dart';
import 'package:tennent_management/raise_complaint_screen.dart';
import 'package:tennent_management/splash_screen.dart';
import 'package:tennent_management/tenant/razorpay.dart';
import 'package:tennent_management/tenant/tenent_dashboard.dart';
import 'package:tennent_management/owner/payment_history_screen.dart';
import 'package:tennent_management/owner/roommate_split_screen.dart';
import 'package:tennent_management/owner/inspection_audit_screen.dart';
import 'package:tennent_management/owner/utility_calculator_screen.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    routes: [
      // Splash Screen
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      // Login Screen
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      // Admin Login
      GoRoute(
        path: '/admin-login',
        builder: (context, state) => const AdminLoginScreen(),
      ),
      // Admin Dashboard
      GoRoute(
        path: '/admin-dashboard',
        builder: (context, state) => const AdminDashboard(),
      ),
      // Owner Dashboard
      GoRoute(
        path: '/owner-dashboard',
        builder: (context, state) => const OwnerDashboard(),
      ),
      // Add House
      GoRoute(
        path: '/add-house',
        builder: (context, state) => const AddHouseScreen(),
      ),
      // Manage Houses
      GoRoute(
        path: '/view-houses',
        builder: (context, state) => const ManageHousesScreen(),
      ),
      // Edit House
      GoRoute(
        path: '/edit-house/:houseId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          return EditHouseScreen(houseId: houseId);
        },
      ),
      // View Flats for a House
      GoRoute(
        path: '/view-flats/:houseId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          return ViewFlatsScreen(houseId: houseId);
        },
      ),
      // Add Flat
      GoRoute(
        path: '/add-flat/:houseId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          return AddFlatScreen(houseId: houseId);
        },
      ),
      // Edit Flat
      GoRoute(
        path: '/edit-flat/:houseId/:flatId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          final flatId = state.pathParameters['flatId']!;
          return EditFlatScreen(houseId: houseId, flatId: flatId);
        },
      ),
      // Manage Flats
      GoRoute(
        path: '/manage-flats/:houseId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          return ManageFlatsScreen(houseId: houseId);
        },
      ),
      // Assign Tenant to Flat
      GoRoute(
        path: '/assign-tenant/:houseId/:flatId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          final flatId = state.pathParameters['flatId']!;
          return AssignTenantScreen(houseId: houseId, flatId: flatId);
        },
      ),
      // Request Payment
      GoRoute(
        path: '/request-payment/:houseId/:flatId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          final flatId = state.pathParameters['flatId']!;
          return RequestPaymentScreen(houseId: houseId, flatId: flatId);
        },
      ),
      // Roommate Multi-Payer Split
      GoRoute(
        path: '/roommate-split/:houseId/:flatId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          final flatId = state.pathParameters['flatId']!;
          return RoommateSplitScreen(houseId: houseId, flatId: flatId);
        },
      ),
      // Move-In / Move-Out Inspection & Escrow Audit
      GoRoute(
        path: '/inspection/:houseId/:flatId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          final flatId = state.pathParameters['flatId']!;
          return InspectionAuditScreen(houseId: houseId, flatId: flatId);
        },
      ),
      // Sub-Meter Utility Calculator
      GoRoute(
        path: '/utility-calculator/:houseId/:flatId',
        builder: (context, state) {
          final houseId = state.pathParameters['houseId']!;
          final flatId = state.pathParameters['flatId']!;
          return UtilityCalculatorScreen(houseId: houseId, flatId: flatId);
        },
      ),
      // Manage Tenants
      GoRoute(
        path: '/manage-tenants',
        builder: (context, state) => const ManageTenantsScreen(),
      ),
      GoRoute(
        path: '/manage-payments',
        builder: (context, state) => const ManagePaymentsScreen(),
      ),

      // Owner Profile
      GoRoute(
        path: '/owner-profile',
        builder: (context, state) => const OwnerProfileScreen(),
      ),
      // View Complaints
      GoRoute(
        path: '/view-complaints',
        builder: (context, state) => const OwnerComplaintScreen(),
      ),
      // Raise Complaint
      GoRoute(
          path: '/raise-complaint/:tenantid',
          builder: (context, state) {
            final tenantid = state.pathParameters['tenantid']!;
            return RaiseComplaintScreen(tenantId: tenantid);
          }),
      // Tenant Login
      GoRoute(
        path: '/tenant-login',
        builder: (context, state) => const TenantLoginScreen(),
      ),
      // Tenant Dashboard
      GoRoute(
        path: '/tenant-dashboard/:tenantid',
        builder: (context, state) {
          final tenantid = state.pathParameters['tenantid']!;
          return TenantDashboard(tenantId: tenantid);
        },
      ),
      GoRoute(
        path: '/payment-history/:tenantId',
        builder: (context, state) {
          final tenantId = state.pathParameters['tenantId']!;
          return PaymentHistoryScreen(tenantId: tenantId);
        },
      ),
      GoRoute(
        path: '/razorpay-payment/:tenantId/:paymentId/:amount',
        builder: (context, state) {
          final tenantId = state.pathParameters['tenantId']!;
          final paymentId = state.pathParameters['paymentId']!;
          final amount = double.parse(state.pathParameters['amount']!);
          return DummyPaymentScreen(
            tenantId: tenantId,
            paymentId: paymentId,
            amount: amount,
          );
        },
      ),

      // Signup Screen
      GoRoute(
        path: '/signup',
        builder: (context, state) => const OwnerSignupScreen(),
      ),
    ],
  );
}
