import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import '../errors/app_exceptions.dart' as app_exceptions;

class SupabaseService {
  static SupabaseService? _instance;
  static SupabaseService get instance => _instance ??= SupabaseService._();
  
  static bool _isInitialized = false;
  
  SupabaseService._();
  
  SupabaseClient get client => Supabase.instance.client;
  
  bool get isInitialized => _isInitialized;
  
  static Future<void> initialize() async {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
        debug: AppConfig.debugMode,
      );
      _isInitialized = true;
    } catch (e) {
      _isInitialized = false;
      throw app_exceptions.AppException('Erro ao inicializar Supabase: $e');
    }
  }
  
  // Auth methods
  User? get currentUser => client.auth.currentUser;
  
  bool get isAuthenticated => currentUser != null;
  
  String? get currentUserId => currentUser?.id;
  
  Future<AuthResponse> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final response = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      
      if (response.user == null) {
        throw const app_exceptions.AuthException('Credenciais inválidas');
      }
      
      return response;
    } on AuthException catch (e) {
      // Mapear erros específicos do Supabase
      throw _mapSupabaseAuthError(e);
    } on app_exceptions.AuthException catch (e) {
      throw app_exceptions.AuthException(e.message);
    } catch (e) {
      if (e.toString().contains('network') || e.toString().contains('connection')) {
        throw const app_exceptions.NetworkException('Erro de conexão. Verifique sua internet.');
      }
      throw app_exceptions.AppException('Erro ao fazer login: $e');
    }
  }
  
  Future<AuthResponse> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final response = await client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
        },
      );
      
      if (response.user == null) {
        throw const app_exceptions.AuthException('Erro ao criar conta');
      }
      
      // Create profile
      await _createUserProfile(
        userId: response.user!.id,
        email: email,
        fullName: fullName,
      );
      
      return response;
    } on AuthException catch (e) {
      // Mapear erros específicos do Supabase
      throw _mapSupabaseAuthError(e);
    } on app_exceptions.AuthException catch (e) {
      throw app_exceptions.AuthException(e.message);
    } catch (e) {
      if (e.toString().contains('network') || e.toString().contains('connection')) {
        throw const app_exceptions.NetworkException('Erro de conexão. Verifique sua internet.');
      }
      throw app_exceptions.AppException('Erro ao criar conta: $e');
    }
  }
  
  Future<void> signOut() async {
    try {
      await client.auth.signOut();
    } catch (e) {
      throw app_exceptions.AppException('Erro ao fazer logout: $e');
    }
  }
  
  Future<void> resetPassword(String email) async {
    try {
      await client.auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      // Mapear erros específicos do Supabase
      throw _mapSupabaseAuthError(e);
    } catch (e) {
      if (e.toString().contains('network') || e.toString().contains('connection')) {
        throw const app_exceptions.NetworkException('Erro de conexão. Verifique sua internet.');
      }
      throw app_exceptions.AppException('Erro ao enviar email de recuperação: $e');
    }
  }
  
  // Error mapping helper
  app_exceptions.AppException _mapSupabaseAuthError(AuthException error) {
    final message = error.message.toLowerCase();
    
    // Mapear códigos de erro específicos do Supabase
    if (message.contains('invalid_credentials') || 
        message.contains('invalid login credentials') ||
        message.contains('email not confirmed')) {
      return const app_exceptions.AuthException('Email ou senha incorretos');
    }
    
    if (message.contains('email_address_invalid') ||
        message.contains('invalid email')) {
      return const app_exceptions.ValidationException('Email inválido');
    }
    
    if (message.contains('password_too_short') ||
        message.contains('weak_password')) {
      return const app_exceptions.ValidationException('Senha muito fraca. Use pelo menos 8 caracteres');
    }
    
    if (message.contains('email_address_not_authorized') ||
        message.contains('signup_disabled')) {
      return const app_exceptions.AuthException('Cadastro não autorizado para este email');
    }
    
    if (message.contains('user_already_registered') ||
        message.contains('email_address_already_registered')) {
      return const app_exceptions.AuthException('Este email já está cadastrado');
    }
    
    if (message.contains('rate_limit') ||
        message.contains('too_many_requests')) {
      return const app_exceptions.AuthException('Muitas tentativas. Tente novamente em alguns minutos');
    }
    
    if (message.contains('network') ||
        message.contains('connection') ||
        message.contains('timeout')) {
      return const app_exceptions.NetworkException('Erro de conexão. Verifique sua internet');
    }
    
    // Erro genérico de autenticação
    return app_exceptions.AuthException(error.message);
  }
  
  // Profile methods
  Future<void> _createUserProfile({
    required String userId,
    required String email,
    required String fullName,
  }) async {
    try {
      await client.from('profiles').insert({
        'id': userId,
        'email': email,
        'full_name': fullName,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw app_exceptions.AppException('Erro ao criar perfil: $e');
    }
  }
  
  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final response = await client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      
      return response;
    } catch (e) {
      throw app_exceptions.AppException('Erro ao buscar perfil: $e');
    }
  }
  
  Future<void> updateUserProfile({
    required String userId,
    required Map<String, dynamic> data,
  }) async {
    try {
      await client
          .from('profiles')
          .update({
            ...data,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);
    } catch (e) {
      throw app_exceptions.AppException('Erro ao atualizar perfil: $e');
    }
  }
  
  // Generic CRUD operations
  Future<List<Map<String, dynamic>>> select({
    required String table,
    String columns = '*',
    Map<String, dynamic>? filters,
    String? orderBy,
    bool ascending = true,
    int? limit,
    int? offset,
  }) async {
    try {
      dynamic query = client.from(table).select(columns);
      
      // Apply filters
      if (filters != null) {
        filters.forEach((key, value) {
          query = query.eq(key, value);
        });
      }
      
      // Apply user filter for RLS
      if (currentUserId != null) {
        query = query.eq('user_id', currentUserId!);
      }
      
      // Apply ordering
      if (orderBy != null) {
        query = query.order(orderBy, ascending: ascending);
      }
      
      // Apply pagination
      if (limit != null) {
        query = query.limit(limit);
      }
      
      if (offset != null) {
        query = query.range(offset, offset + (limit ?? 20) - 1);
      }
      
      final response = await query;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw app_exceptions.AppException('Erro ao buscar dados de $table: $e');
    }
  }
  
  Future<Map<String, dynamic>?> selectSingle({
    required String table,
    required String id,
    String columns = '*',
  }) async {
    try {
      var query = client.from(table).select(columns).eq('id', id);
      
      // Apply user filter for RLS
      if (currentUserId != null) {
        query = query.eq('user_id', currentUserId!);
      }
      
      final response = await query.maybeSingle();
      return response;
    } catch (e) {
      throw app_exceptions.AppException('Erro ao buscar item de $table: $e');
    }
  }
  
  Future<Map<String, dynamic>> insert({
    required String table,
    required Map<String, dynamic> data,
  }) async {
    try {
      final insertData = {
        ...data,
        'user_id': currentUserId,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      
      final response = await client
          .from(table)
          .insert(insertData)
          .select()
          .single();
      
      return response;
    } catch (e) {
      throw app_exceptions.AppException('Erro ao inserir em $table: $e');
    }
  }
  
  Future<Map<String, dynamic>> update({
    required String table,
    required String id,
    required Map<String, dynamic> data,
  }) async {
    try {
      final updateData = {
        ...data,
        'updated_at': DateTime.now().toIso8601String(),
      };
      
      var query = client.from(table).update(updateData).eq('id', id);
      
      // Apply user filter for RLS
      if (currentUserId != null) {
        query = query.eq('user_id', currentUserId!);
      }
      
      final response = await query.select().single();
      return response;
    } catch (e) {
      throw app_exceptions.AppException('Erro ao atualizar $table: $e');
    }
  }
  
  Future<void> delete({
    required String table,
    required String id,
  }) async {
    try {
      var query = client.from(table).delete().eq('id', id);
      
      // Apply user filter for RLS
      if (currentUserId != null) {
        query = query.eq('user_id', currentUserId!);
      }
      
      await query;
    } catch (e) {
      throw app_exceptions.AppException('Erro ao deletar de $table: $e');
    }
  }
  
  // Real-time subscriptions
  RealtimeChannel subscribeToTable({
    required String table,
    required void Function(PostgresChangePayload) onData,
    void Function(String)? onError,
  }) {
    final channel = client
        .channel('public:$table')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: onData,
        )
        .subscribe();
    
    return channel;
  }
  
  void unsubscribe(RealtimeChannel channel) {
    client.removeChannel(channel);
  }
}