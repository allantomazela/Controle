import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'core/services/supabase_service.dart';
import 'core/services/sync_service.dart';
import 'core/database/app_database.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_router.dart';
import 'core/errors/app_exceptions.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Load environment variables
    await _loadEnvironment();
    
    // Load saved configuration
    await AppConfig.loadConfig();
    
    // Initialize Supabase if configured
    if (AppConfig.hasSupabaseConfig) {
      await SupabaseService.initialize();
    }
    
    // Initialize Database
    await AppDatabase.initialize();
    
    // Initialize Sync Service
    SyncService.instance.initialize(AppDatabase.instance);
    
    // Set preferred orientations
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    
    // Set system UI overlay style
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
    
    runApp(const ProviderScope(child: ReplayControleApp()));
  } catch (e, stackTrace) {
    // Handle initialization errors
    debugPrint('Erro na inicialização: $e');
    debugPrint('StackTrace: $stackTrace');
    
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.red,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Erro na inicialização',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ExceptionHandler.getDisplayMessage(
                    AppException('Erro na inicialização: $e'),
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    // Restart app
                    main();
                  },
                  child: const Text('Tentar Novamente'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _loadEnvironment() async {
  try {
    // Try to load environment-specific file first
    const environment = String.fromEnvironment('ENVIRONMENT', defaultValue: 'development');
    
    switch (environment) {
      case 'production':
        await dotenv.load(fileName: '.env-prod');
        break;
      case 'staging':
        await dotenv.load(fileName: '.env-homolog');
        break;
      default:
        await dotenv.load(fileName: '.env-dev');
        break;
    }
  } catch (e) {
    // Fallback to default .env file
    try {
      await dotenv.load(fileName: '.env');
    } catch (e) {
      debugPrint('Nenhum arquivo .env encontrado. Usando configurações padrão.');
    }
  }
}

class ReplayControleApp extends ConsumerWidget {
  const ReplayControleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: AppConfig.debugMode,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaler.scale(1.0).clamp(0.8, 1.2),
            ),
          ),
          child: child!,
        );
      },
    );
  }
}
