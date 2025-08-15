import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static String get supabaseUrl => _supabaseUrl ?? dotenv.env['SUPABASE_URL'] ?? '';
  static String get supabaseAnonKey => _supabaseAnonKey ?? dotenv.env['SUPABASE_ANON_KEY'] ?? '';
  
  // Runtime configuration overrides
  static String? _supabaseUrl;
  static String? _supabaseAnonKey;
  static String get environment => dotenv.env['ENVIRONMENT'] ?? 'development';
  static bool get debugMode => dotenv.env['DEBUG_MODE'] == 'true';
  static int get apiTimeout => int.tryParse(dotenv.env['API_TIMEOUT'] ?? '30000') ?? 30000;
  static String get logLevel => dotenv.env['LOG_LEVEL'] ?? 'info';
  
  // Cache configurations
  static int get cacheDuration => int.tryParse(dotenv.env['CACHE_DURATION'] ?? '600') ?? 600;
  
  // Sync configurations
  static int get syncInterval => int.tryParse(dotenv.env['SYNC_INTERVAL'] ?? '120') ?? 120;
  static bool get offlineMode => dotenv.env['OFFLINE_MODE'] == 'true';
  
  // Notification configurations
  static bool get notificationEnabled => dotenv.env['NOTIFICATION_ENABLED'] == 'true';
  
  // External APIs
  static String get correiosApiUrl => dotenv.env['CORREIOS_API_URL'] ?? 'https://viacep.com.br/ws';
  static String get correiosApiKey => dotenv.env['CORREIOS_API_KEY'] ?? '';
  
  // App constants
  static const String appName = 'Replay Controle';
  static const String appVersion = '1.0.0';
  
  // Database
  static const String localDatabaseName = 'replay_controle.db';
  
  // Validation
  static bool get isConfigValid {
    return supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  }
  
  // Environment checks
  static bool get isDevelopment => environment == 'development';
  static bool get isStaging => environment == 'staging';
  static bool get isProduction => environment == 'production';
  
  /// Load configuration from SharedPreferences
  static Future<void> loadConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _supabaseUrl = prefs.getString('supabase_url');
      _supabaseAnonKey = prefs.getString('supabase_anon_key');
    } catch (e) {
      // Ignore errors and use default values
    }
  }
  
  /// Update Supabase configuration and save to SharedPreferences
  static Future<void> updateSupabaseConfig({
    required String url,
    required String anonKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    
    _supabaseUrl = url;
    _supabaseAnonKey = anonKey;
    
    await prefs.setString('supabase_url', url);
    await prefs.setString('supabase_anon_key', anonKey);
  }
  
  /// Clear saved Supabase configuration
  static Future<void> clearSupabaseConfig() async {
    final prefs = await SharedPreferences.getInstance();
    
    _supabaseUrl = null;
    _supabaseAnonKey = null;
    
    await prefs.remove('supabase_url');
    await prefs.remove('supabase_anon_key');
  }
  
  /// Check if Supabase is configured (either from env or saved config)
  static bool get hasSupabaseConfig {
    return supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  }
}