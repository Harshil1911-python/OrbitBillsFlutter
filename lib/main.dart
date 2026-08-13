import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'utils/constants.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/admin_home_screen.dart';
import 'screens/billing_screen.dart';
import 'screens/accountant_screen.dart';
import 'screens/products_screen.dart';
import 'screens/clients_screen.dart';
import 'screens/invoices_screen.dart';
import 'screens/more_modules_screen.dart';
import 'screens/charts_screen.dart';
import 'screens/invoice_layout_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.instance.init();
  } catch (_) {}

  // Warm up SQLite
  await DatabaseService.instance.database;
  final auth = AuthService();
  await auth.loadSession();
  runApp(
    ChangeNotifierProvider.value(
      value: auth,
      child: const OrbitBillsApp(),
    ),
  );
}

class OrbitBillsApp extends StatelessWidget {
  const OrbitBillsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(AppConstants.brandColorValue),
          primary: const Color(AppConstants.brandColorValue),
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(AppConstants.brandColorValue),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(AppConstants.brandColorValue),
          foregroundColor: Colors.white,
        ),
      ),
      home: const SplashScreen(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/admin': (_) => const AdminHomeScreen(),
        '/billing': (_) => const BillingScreen(),
        '/accountant': (_) => const AccountantScreen(),
        '/products': (_) => const ProductsScreen(),
        '/clients': (_) => const ClientsScreen(),
        '/invoices': (_) => const InvoicesScreen(),
        '/more': (_) => const MoreModulesScreen(),
        '/charts': (_) => const ChartsScreen(),
        '/invoice_layout': (_) => const InvoiceLayoutScreen(),
      },
    );
  }
}
