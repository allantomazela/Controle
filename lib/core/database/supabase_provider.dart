import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';

/// Provider para o cliente Supabase
/// 
/// Este provider fornece acesso ao cliente Supabase em toda a aplicação
/// através do Riverpod. É inicializado automaticamente quando o Supabase
/// é configurado no main.dart.
final supabaseProvider = Provider<SupabaseClient>((ref) {
  if (!SupabaseService.instance.isInitialized) {
    throw Exception('Supabase não foi inicializado. Verifique a configuração.');
  }
  return SupabaseService.instance.client;
});

/// Provider para verificar se o Supabase está inicializado
final supabaseInitializedProvider = Provider<bool>((ref) {
  return SupabaseService.instance.isInitialized;
});

/// Provider para o usuário atual autenticado
final currentUserProvider = StreamProvider<User?>((ref) {
  final client = ref.watch(supabaseProvider);
  return client.auth.onAuthStateChange.map((data) => data.session?.user);
});

/// Provider para verificar se o usuário está autenticado
final isAuthenticatedProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user.when(
    data: (user) => user != null,
    loading: () => false,
    error: (_, __) => false,
  );
});

/// Provider para o ID do usuário atual
final currentUserIdProvider = Provider<String?>((ref) {
  final user = ref.watch(currentUserProvider);
  return user.when(
    data: (user) => user?.id,
    loading: () => null,
    error: (_, __) => null,
  );
});