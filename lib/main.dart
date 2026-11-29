import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/about_us_page.dart';
import 'package:hardware_manufacturing/screen/add_cart.dart';
import 'package:hardware_manufacturing/screen/addproduct_page.dart';
import 'package:hardware_manufacturing/screen/admin_order_details_page.dart';
import 'package:hardware_manufacturing/screen/admin_profile_page.dart'
    show AdminProfilePageScreen;
import 'package:hardware_manufacturing/screen/admin_reports_page.dart';
import 'package:hardware_manufacturing/screen/admin_settings_page.dart';
import 'package:hardware_manufacturing/screen/asign_ordar_page.dart';
import 'package:hardware_manufacturing/screen/categories_page.dart';
import 'package:hardware_manufacturing/screen/checkout.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/create_account_page.dart';
import 'package:hardware_manufacturing/screen/dashbord_page.dart';
import 'package:hardware_manufacturing/screen/deliver_staff_page.dart';
import 'package:hardware_manufacturing/screen/delivery_dashboard_page.dart';
import 'package:hardware_manufacturing/screen/delivery_orders_pages.dart';
import 'package:hardware_manufacturing/screen/delivery_settings_page.dart';
import 'package:hardware_manufacturing/screen/delivery_updates_page.dart';
import 'package:hardware_manufacturing/screen/first_page.dart';
import 'package:hardware_manufacturing/screen/forgot_password_page.dart';
import 'package:hardware_manufacturing/screen/inventory_page.dart';
import 'package:hardware_manufacturing/screen/login_page.dart';
import 'package:hardware_manufacturing/screen/notification_page.dart';
import 'package:hardware_manufacturing/screen/notifications_page.dart';
import 'package:hardware_manufacturing/screen/ordar_page.dart';
import 'package:hardware_manufacturing/screen/order_detail.dart';
import 'package:hardware_manufacturing/screen/order_details_page.dart';
import 'package:hardware_manufacturing/screen/order_placed.dart';
import 'package:hardware_manufacturing/screen/product_detail.dart';
import 'package:hardware_manufacturing/screen/product_model.dart';
import 'package:hardware_manufacturing/screen/product_page.dart';
import 'package:hardware_manufacturing/screen/products.dart';
import 'package:hardware_manufacturing/screen/register_page.dart';
import 'package:hardware_manufacturing/screen/role_login_page.dart';
import 'package:hardware_manufacturing/screen/role_selection_page.dart';
import 'package:hardware_manufacturing/screen/setting.dart';
import 'package:hardware_manufacturing/screen/wishlist_page.dart';
import 'package:hardware_manufacturing/screen/auth_guard.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:hardware_manufacturing/firebase_options.dart';
import 'package:hardware_manufacturing/screen/cart_store.dart';
import 'package:hardware_manufacturing/screen/wishlist_store.dart';
import 'package:hardware_manufacturing/screen/notification_store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    CartStore.bindToAuthChanges();
    WishlistStore.bindToAuthChanges();
    NotificationStore.bindToAuthChanges();
  } catch (e) {
    runApp(FirebaseStartupErrorApp(error: e));
    return;
  }
  runApp(const MyApp());
}

WidgetBuilder _customerRoute(Widget child) => (_) => AuthGuard(
      requiredRole: 'Customer',
      child: child,
    );

WidgetBuilder _adminRoute(Widget child) => (_) => AuthGuard(
      requiredRole: 'Admin',
      child: child,
    );

WidgetBuilder _deliveryRoute(Widget child) => (_) => AuthGuard(
      requiredRole: 'Delivery',
      child: child,
    );

class FirebaseStartupErrorApp extends StatelessWidget {
  const FirebaseStartupErrorApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Firebase could not start. Check your connection and Firebase configuration, then restart the app.\n\n$error',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BuildTech Hardware',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Arial',
        scaffoldBackgroundColor: kPageGrey,
        colorScheme: ColorScheme.fromSeed(seedColor: kMidBlue),
        appBarTheme: const AppBarTheme(
          backgroundColor: kAppBarBlue,
          foregroundColor: Colors.black87,
          elevation: 0,
        ),
      ),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: mediaQuery.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.15,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      initialRoute: '/login',
      routes: {
        // ── Customer routes ──
        '/home': _customerRoute(const HomePage()),
        '/login': (_) => const LoginPage(),
        '/register': (_) => const RegisterPage(),
        '/create-account': (_) => const CreateAccountPage(),
        '/forgot-password': (_) => const ForgotPasswordPage(),
        '/about': _customerRoute(const AboutUsPage()),
        '/products': _customerRoute(const ProductsPage()),
        '/wishlist': _customerRoute(const WishlistPage()),
        '/notifications': _customerRoute(const NotificationsPage()),
        '/settings': _customerRoute(const SettingsPage()),
        '/cart': _customerRoute(const CartPage()),
        '/checkout': _customerRoute(const CheckoutPage()),
        '/orders': _customerRoute(const OrderDetailsPage()),
        '/order-placed': _customerRoute(const OrderPlacedPage()),

        // ── Role picker / entry points ──
        '/role-picker': (_) => const RoleSelectionPage(),

        // ── Admin routes ──
        '/admin/login': (_) => const AdminLoginPage(),
        '/admin/dashboard': _adminRoute(const AdminDashboard()),
        '/admin/products': _adminRoute(const ManageProductPage()),
        '/admin/add-product': _adminRoute(const AddProductPage()),
        '/admin/inventory': _adminRoute(const InventoryPage()),
        '/admin/assign-orders': _adminRoute(const AssignOrdersPage()),
        '/admin/categories': _adminRoute(
          const CategoriesPage(adminMode: true),
        ),
        '/admin/customers': _adminRoute(const CustomerPage()),
        '/admin/notifications': _adminRoute(const NotificationPage()),
        '/admin/profile': _adminRoute(const AdminProfilePageScreen()),
        '/admin/delivery-staff': _adminRoute(const DeliveryStaffPage()),
        '/admin/reports': _adminRoute(const AdminReportsPage()),
        '/admin/settings': _adminRoute(const AdminSettingsPage()),
        '/admin/orders': _adminRoute(const InventoryPage()),
        '/admin/order-details': _adminRoute(const OrderDetailsAdminPage()),
        '/admin/product-details': _adminRoute(const OrderDetailsAdminPage()),
        '/admin/users': _adminRoute(const CustomerPage()),
        '/admin/user-details': _adminRoute(const OrderDetailsAdminPage()),

        // ── Delivery routes ──
        '/delivery/login': (_) => const DeliveryLoginPage(),
        '/delivery/dashboard': _deliveryRoute(const DeliveryDashboardPage()),
        '/delivery/assigned-orders': _deliveryRoute(const AssignOrdersPage()),
        '/delivery/updates': _deliveryRoute(const DeliveryUpdatesPage()),
        '/delivery/order-details':
            _deliveryRoute(const DeliveryOrderDetailsScreen()),
        '/delivery/picked-up': _deliveryRoute(const DeliveryPickedUpPage()),
        '/delivery/out-for-delivery':
            _deliveryRoute(const DeliveryOutForDeliveryPage()),
        '/delivery/delivered': _deliveryRoute(const DeliveryDeliveredPage()),
        '/delivery/notifications': _deliveryRoute(
          const NotificationPage(deliveryMode: true),
        ),
        '/delivery/settings': _deliveryRoute(const DeliverySettingsPage()),
        '/delivery/profile': _deliveryRoute(const DeliveryStaffPage()),

        // ── Categories (shared) ──
        '/categories': _customerRoute(const CategoriesPage()),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/product-detail') {
          final product = settings.arguments as Product?;
          if (product == null) {
            return MaterialPageRoute(
              builder: (_) => const Scaffold(
                body: Center(child: Text('No product selected')),
              ),
            );
          }
          return MaterialPageRoute(
            builder: (_) => AuthGuard(
              requiredRole: 'Customer',
              child: ProductDetailsPage(product: product),
            ),
          );
        }
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(child: Text('Page not found')),
          ),
        );
      },
    );
  }
}
