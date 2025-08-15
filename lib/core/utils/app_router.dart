import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_constants.dart';
import '../services/supabase_service.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/inventory/presentation/pages/inventory_page.dart';
import '../../features/products/presentation/pages/add_product_page.dart';
import '../../features/products/presentation/pages/edit_product_page.dart';
import '../../features/products/presentation/pages/product_details_page.dart';
import '../../features/products/presentation/pages/stock_movements_page.dart';
import '../../features/products/presentation/pages/move_stock_page.dart';
import '../../features/sales/presentation/pages/sales_page.dart';
import '../../features/sales/presentation/pages/add_sale_page.dart';
import '../../features/sales/presentation/pages/edit_sale_page.dart';
import '../../features/sales/presentation/pages/sale_details_page.dart';
import '../../features/logistics/presentation/pages/logistics_page.dart';
import '../../features/alerts/presentation/pages/alerts_page.dart';
import '../../features/alerts/presentation/pages/alert_details_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/profile_page.dart';
import '../../features/settings/presentation/pages/sync_page.dart';
import '../../features/settings/presentation/pages/backup_page.dart';
import '../../features/settings/presentation/pages/supabase_config_page.dart';
import '../../shared/components/splash_screen.dart';
import '../../shared/components/main_layout.dart';
import '../../shared/components/error_page.dart';

// Provider para o router
final appRouterProvider = Provider<GoRouter>((ref) {
  return AppRouter.router;
});

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: true,
    redirect: _redirect,
    routes: [
      // Splash Screen
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      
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
      
      // Layout principal com navegação
      ShellRoute(
        builder: (context, state, child) => MainLayout(child: child),
        routes: [
          // Dashboard
          GoRoute(
            path: '/dashboard',
            name: 'dashboard',
            builder: (context, state) => const DashboardPage(),
          ),
          
          // Estoque
          GoRoute(
            path: '/inventory',
            name: 'inventory',
            builder: (context, state) => const InventoryPage(),
            routes: [
              GoRoute(
                path: 'add',
                name: 'inventory-add',
                builder: (context, state) => const AddProductPage(),
              ),
              GoRoute(
                path: 'edit/:id',
                name: 'inventory-edit',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return EditProductPage(productId: id);
                },
              ),
              GoRoute(
                path: 'details/:id',
                name: 'inventory-details',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return ProductDetailsPage(productId: id);
                },
              ),
              GoRoute(
                path: 'movements/:productId',
                name: 'stock-movements',
                builder: (context, state) {
                  final productId = state.pathParameters['productId']!;
                  return StockMovementsPage(productId: productId);
                },
              ),
              GoRoute(
                path: 'movements/add/:productId',
                name: 'stock-movements-add',
                builder: (context, state) {
                  final productId = state.pathParameters['productId']!;
                  return MoveStockPage(productId: productId);
                },
              ),
            ],
          ),
          
          // Vendas
          GoRoute(
            path: '/sales',
            name: 'sales',
            builder: (context, state) => const SalesPage(),
            routes: [
              GoRoute(
                path: 'add',
                name: 'sales-add',
                builder: (context, state) => const AddSalePage(),
              ),
              GoRoute(
                path: 'edit/:id',
                name: 'sales-edit',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return EditSalePage(orderId: id);
                },
              ),
              GoRoute(
                path: 'details/:id',
                name: 'sales-details',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return SaleDetailsPage(orderId: id);
                },
              ),
            ],
          ),
          
          // Logística
          GoRoute(
            path: '/logistics',
            name: 'logistics',
            builder: (context, state) => const LogisticsPage(),
            routes: [
              GoRoute(
                path: 'shipping/:id',
                name: 'shipping-details',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return SaleDetailsPage(orderId: id); // Reutilizando página de detalhes de venda
                },
              ),
              GoRoute(
                path: 'tracking',
                name: 'tracking',
                builder: (context, state) => const LogisticsPage(), // Usando página principal por enquanto
              ),
            ],
          ),
          
          // Alertas
          GoRoute(
            path: '/alerts',
            name: 'alerts',
            builder: (context, state) => const AlertsPage(),
            routes: [
              GoRoute(
                path: 'details/:id',
                name: 'alert-details',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return AlertDetailsPage(alertId: id);
                },
              ),
            ],
          ),
          
          // Configurações
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsPage(),
            routes: [
              GoRoute(
                path: 'profile',
                name: 'profile',
                builder: (context, state) => const ProfilePage(),
              ),
              GoRoute(
                path: 'sync',
                name: 'sync',
                builder: (context, state) => const SyncPage(),
              ),
              GoRoute(
                path: 'backup',
                name: 'backup',
                builder: (context, state) => const BackupPage(),
              ),
              GoRoute(
                path: 'supabase-config',
                name: 'supabase-config',
                builder: (context, state) => const SupabaseConfigPage(),
              ),
            ],
          ),
        ],
      ),
    ],
    
    // Tratamento de erros
    errorBuilder: (context, state) => ErrorPage(
      error: state.error.toString(),
      onRetry: () => context.go('/dashboard'),
    ),
  );
  
  // Lógica de redirecionamento
  static String? _redirect(BuildContext context, GoRouterState state) {
    final isLoggedIn = SupabaseService.instance.isAuthenticated;
    final isOnAuthPage = [
      '/login',
      '/register',
      '/forgot-password',
    ].contains(state.matchedLocation);
    
    final isOnSplash = state.matchedLocation == '/splash';
    
    // Se está na splash, deixa continuar
    if (isOnSplash) {
      return null;
    }
    
    // Se não está logado e não está em página de auth, vai para login
    if (!isLoggedIn && !isOnAuthPage) {
      return '/login';
    }
    
    // Se está logado e está em página de auth, vai para dashboard
    if (isLoggedIn && isOnAuthPage) {
      return '/dashboard';
    }
    
    // Caso contrário, deixa continuar
    return null;
  }
}

// Extensões para facilitar navegação
extension GoRouterExtension on BuildContext {
  void pushNamed(String name, {Map<String, String>? pathParameters, Map<String, dynamic>? queryParameters}) {
    GoRouter.of(this).pushNamed(name, pathParameters: pathParameters ?? {}, queryParameters: queryParameters ?? {});
  }
  
  void goNamed(String name, {Map<String, String>? pathParameters, Map<String, dynamic>? queryParameters}) {
    GoRouter.of(this).goNamed(name, pathParameters: pathParameters ?? {}, queryParameters: queryParameters ?? {});
  }
  
  void pop() {
    GoRouter.of(this).pop();
  }
  
  bool canPop() {
    return GoRouter.of(this).canPop();
  }
}