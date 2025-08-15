import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Importações das páginas
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/inventory/presentation/pages/inventory_page.dart';
import '../../features/products/presentation/pages/add_product_page.dart';
import '../../features/products/presentation/pages/product_details_page.dart';
import '../../features/products/presentation/pages/edit_product_page.dart';
import '../../features/products/presentation/pages/move_stock_page.dart';
import '../../features/products/presentation/pages/stock_movements_page.dart';
import '../../features/sales/presentation/pages/sales_page.dart';
import '../../features/sales/presentation/pages/add_sale_page.dart';
import '../../features/sales/presentation/pages/sale_details_page.dart';
import '../../features/sales/presentation/pages/edit_sale_page.dart';
import '../../features/logistics/presentation/pages/logistics_page.dart';
import '../../features/alerts/presentation/pages/alerts_page.dart';
import '../../features/alerts/presentation/pages/alert_details_page.dart';
import '../../features/reports/presentation/pages/reports_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/profile_page.dart';
import '../../features/settings/presentation/pages/sync_page.dart';
import '../../features/settings/presentation/pages/backup_page.dart';
import '../errors/error_page.dart';

// Provider para o roteador
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    errorBuilder: (context, state) => ErrorPage(
      error: state.error?.toString() ?? 'Página não encontrada',
    ),
    routes: [
      // Rotas de autenticação
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      
      // Rota principal - Dashboard
      GoRoute(
        path: '/dashboard',
        name: 'dashboard',
        builder: (context, state) => const DashboardPage(),
      ),
      
      // Rotas de inventário
      GoRoute(
        path: '/inventory',
        name: 'inventory',
        builder: (context, state) => const InventoryPage(),
      ),
      
      // Rotas de produtos
      GoRoute(
        path: '/products/add',
        name: 'add-product',
        builder: (context, state) => const AddProductPage(),
      ),
      GoRoute(
        path: '/products/:id',
        name: 'product-details',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return ProductDetailsPage(productId: productId);
        },
      ),
      GoRoute(
        path: '/products/:id/edit',
        name: 'edit-product',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return EditProductPage(productId: productId);
        },
      ),
      GoRoute(
        path: '/products/:id/move-stock',
        name: 'move-stock',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return MoveStockPage(productId: productId);
        },
      ),
      GoRoute(
        path: '/products/:id/stock-movements',
        name: 'stock-movements',
        builder: (context, state) {
          final productId = state.pathParameters['id']!;
          return StockMovementsPage(productId: productId);
        },
      ),
      
      // Rotas de vendas
      GoRoute(
        path: '/sales',
        name: 'sales',
        builder: (context, state) => const SalesPage(),
      ),
      GoRoute(
        path: '/sales/add',
        name: 'add-sale',
        builder: (context, state) => const AddSalePage(),
      ),
      GoRoute(
        path: '/sales/:id',
        name: 'sale-details',
        builder: (context, state) {
          final orderId = state.pathParameters['id']!;
          return SaleDetailsPage(orderId: orderId);
        },
      ),
      GoRoute(
        path: '/sales/:id/edit',
        name: 'edit-sale',
        builder: (context, state) {
          final orderId = state.pathParameters['id']!;
          return EditSalePage(orderId: orderId);
        },
      ),
      
      // Rotas de logística
      GoRoute(
        path: '/logistics',
        name: 'logistics',
        builder: (context, state) => const LogisticsPage(),
      ),
      
      // Rotas de alertas
      GoRoute(
        path: '/alerts',
        name: 'alerts',
        builder: (context, state) => const AlertsPage(),
      ),
      GoRoute(
        path: '/alerts/:id',
        name: 'alert-details',
        builder: (context, state) {
          final alertId = state.pathParameters['id']!;
          return AlertDetailsPage(alertId: alertId);
        },
      ),
      
      // Rotas de relatórios
      GoRoute(
        path: '/reports',
        name: 'reports',
        builder: (context, state) => const ReportsPage(),
      ),
      
      // Rotas de configurações
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/settings/profile',
        name: 'profile',
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: '/settings/sync',
        name: 'sync',
        builder: (context, state) => const SyncPage(),
      ),
      GoRoute(
        path: '/settings/backup',
        name: 'backup',
        builder: (context, state) => const BackupPage(),
      ),
    ],
  );
});

// Classe com constantes de rotas para facilitar navegação
class AppRoutes {
  // Autenticação
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  
  // Principal
  static const String dashboard = '/dashboard';
  
  // Inventário
  static const String inventory = '/inventory';
  
  // Produtos
  static const String addProduct = '/products/add';
  static String productDetails(String id) => '/products/$id';
  static String editProduct(String id) => '/products/$id/edit';
  static String moveStock(String id) => '/products/$id/move-stock';
  static String stockMovements(String id) => '/products/$id/stock-movements';
  
  // Vendas
  static const String sales = '/sales';
  static const String addSale = '/sales/add';
  static String saleDetails(String id) => '/sales/$id';
  static String editSale(String id) => '/sales/$id/edit';
  
  // Logística
  static const String logistics = '/logistics';
  
  // Alertas
  static const String alerts = '/alerts';
  static String alertDetails(String id) => '/alerts/$id';
  
  // Relatórios
  static const String reports = '/reports';
  
  // Configurações
  static const String settings = '/settings';
  static const String profile = '/settings/profile';
  static const String sync = '/settings/sync';
  static const String backup = '/settings/backup';
}