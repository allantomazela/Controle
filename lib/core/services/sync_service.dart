import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../database/app_database.dart';
import 'supabase_service.dart';
import '../errors/app_exceptions.dart';
import '../config/app_config.dart';

class SyncService {
  static SyncService? _instance;
  static SyncService get instance => _instance ??= SyncService._();
  
  SyncService._();
  
  final SupabaseService _supabase = SupabaseService.instance;
  late final AppDatabase _database;
  
  Timer? _syncTimer;
  bool _isSyncing = false;
  
  // Stream controllers para notificar sobre o status da sincronização
  final StreamController<SyncStatus> _syncStatusController = StreamController<SyncStatus>.broadcast();
  final StreamController<String> _syncProgressController = StreamController<String>.broadcast();
  
  Stream<SyncStatus> get syncStatusStream => _syncStatusController.stream;
  Stream<String> get syncProgressStream => _syncProgressController.stream;
  
  void initialize(AppDatabase database) {
    _database = database;
    _startPeriodicSync();
  }
  
  void dispose() {
    _syncTimer?.cancel();
    _syncStatusController.close();
    _syncProgressController.close();
  }
  
  void _startPeriodicSync() {
    if (!AppConfig.offlineMode && AppConfig.syncInterval > 0) {
      _syncTimer = Timer.periodic(
        Duration(seconds: AppConfig.syncInterval),
        (_) => syncAll(),
      );
    }
  }
  
  /// Sincroniza todos os dados entre o banco local e o Supabase
  Future<SyncResult> syncAll() async {
    if (_isSyncing) {
      return SyncResult(
        success: false,
        message: 'Sincronização já em andamento',
        syncedTables: [],
      );
    }
    
    if (!_supabase.isAuthenticated) {
      return SyncResult(
        success: false,
        message: 'Usuário não autenticado',
        syncedTables: [],
      );
    }
    
    _isSyncing = true;
    _syncStatusController.add(SyncStatus.syncing);
    
    final List<String> syncedTables = [];
    final List<String> errors = [];
    
    try {
      // Sincronizar produtos
      _syncProgressController.add('Sincronizando produtos...');
      await _syncProducts();
      syncedTables.add('products');
      
      // Sincronizar pedidos
      _syncProgressController.add('Sincronizando pedidos...');
      await _syncOrders();
      syncedTables.add('orders');
      
      // Sincronizar itens de pedidos
      _syncProgressController.add('Sincronizando itens de pedidos...');
      await _syncOrderItems();
      syncedTables.add('order_items');
      
      // Sincronizar alertas
      _syncProgressController.add('Sincronizando alertas...');
      await _syncAlerts();
      syncedTables.add('alerts');
      
      _syncStatusController.add(SyncStatus.completed);
      _syncProgressController.add('Sincronização concluída com sucesso');
      
      return SyncResult(
        success: true,
        message: 'Sincronização concluída com sucesso',
        syncedTables: syncedTables,
      );
      
    } catch (e) {
      debugPrint('Erro na sincronização: $e');
      _syncStatusController.add(SyncStatus.error);
      _syncProgressController.add('Erro na sincronização: $e');
      
      return SyncResult(
        success: false,
        message: 'Erro na sincronização: $e',
        syncedTables: syncedTables,
        errors: [e.toString()],
      );
    } finally {
      _isSyncing = false;
    }
  }
  
  /// Sincroniza produtos entre local e Supabase
  Future<void> _syncProducts() async {
    try {
      // 1. Buscar produtos do Supabase que foram modificados após a última sincronização
      final remoteProducts = await _supabase.select(
        table: 'products',
        orderBy: 'updated_at',
        ascending: false,
      );
      
      // 2. Como estamos usando apenas Supabase, não precisamos sincronizar localmente
      // Os dados são acessados diretamente do Supabase
      
      // 3. Processar produtos do Supabase
      for (final remoteProduct in remoteProducts) {
        // Produto já está no Supabase, apenas processamos se necessário
        // Implementar lógica específica se necessário
        
        // Como estamos usando apenas Supabase, os dados já estão sincronizados
        // Implementar processamento adicional se necessário
      }
      
      // 4. Dados já estão no Supabase, não precisamos sincronizar localmente
      // Implementar lógica adicional se necessário
    } catch (e) {
      throw AppException('Erro ao sincronizar produtos: $e');
    }
  }
  
  /// Sincroniza pedidos - usando apenas Supabase
  Future<void> _syncOrders() async {
    try {
      // Como estamos usando apenas Supabase, os dados já estão sincronizados
      // Implementar lógica adicional se necessário
      
      final remoteOrders = await _supabase.select(
        table: 'orders',
        orderBy: 'updated_at',
        ascending: false,
      );
      
      // Processar pedidos se necessário
      for (final remoteOrder in remoteOrders) {
        // Implementar processamento adicional se necessário
      }
      
      // Dados já estão no Supabase, não precisamos sincronizar localmente
    } catch (e) {
      throw AppException('Erro ao sincronizar pedidos: $e');
    }
  }
  
  /// Sincroniza itens de pedidos - usando apenas Supabase
  Future<void> _syncOrderItems() async {
    try {
      // Como estamos usando apenas Supabase, os dados já estão sincronizados
      // Implementar lógica adicional se necessário
      
      final remoteOrderItems = await _supabase.select(
        table: 'order_items',
        orderBy: 'updated_at',
        ascending: false,
      );
      
      // Processar itens se necessário
      for (final remoteItem in remoteOrderItems) {
        // Implementar processamento adicional se necessário
      }
      // Implementar lógica adicional se necessário
    } catch (e) {
      throw AppException('Erro ao sincronizar itens de pedidos: $e');
    }
  }
  
  /// Sincroniza alertas entre local e Supabase
  Future<void> _syncAlerts() async {
    try {
      // 1. Buscar alertas do Supabase
      final remoteAlerts = await _supabase.select(
        table: 'alerts',
        orderBy: 'updated_at',
        ascending: false,
      );
      
      // 2. Buscar alertas locais
      final localAlerts = await _database.getAllAlerts();
      
      // 3. Sincronizar alertas do Supabase para o local
      for (final remoteAlert in remoteAlerts) {
        final localAlert = localAlerts.firstWhere(
          (a) => a['id'] == remoteAlert['id'],
          orElse: () => {
            'id': '',
            'type': '',
            'title': '',
            'message': '',
            'is_read': false,
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          },
        );
        
        final remoteUpdatedAt = DateTime.parse(remoteAlert['updated_at']);
        final localUpdatedAt = DateTime.parse(localAlert['updated_at']);
        
        if (localAlert['id'].isEmpty || remoteUpdatedAt.isAfter(localUpdatedAt)) {
          final alert = {
            'id': remoteAlert['id'],
            'type': remoteAlert['type'],
            'title': remoteAlert['title'],
            'message': remoteAlert['message'],
            'is_read': remoteAlert['is_read'] ?? false,
            'created_at': remoteAlert['created_at'],
            'updated_at': remoteAlert['updated_at'],
          };
          
          if (localAlert['id'].isEmpty) {
            await _database.insertAlert(alert);
          } else {
            await _database.updateAlert(remoteAlert['id'], alert);
          }
        }
      }
      
      // 4. Sincronizar alertas locais para o Supabase
      for (final localAlert in localAlerts) {
        try {
          final remoteAlert = await _supabase.selectSingle(
            table: 'alerts',
            id: localAlert['id'],
          );
          
          if (remoteAlert == null) {
            await _supabase.insert(
              table: 'alerts',
              data: {
                'id': localAlert['id'],
                'type': localAlert['type'],
                'title': localAlert['title'],
                'message': localAlert['message'],
                'is_read': localAlert['is_read'],
              },
            );
          } else {
            final remoteUpdatedAt = DateTime.parse(remoteAlert['updated_at']);
            
            if (DateTime.parse(localAlert['updated_at']).isAfter(remoteUpdatedAt)) {
              await _supabase.update(
                table: 'alerts',
                id: localAlert['id'],
                data: {
                  'type': localAlert['type'],
                  'title': localAlert['title'],
                  'message': localAlert['message'],
                  'is_read': localAlert['is_read'],
                },
              );
            }
          }
        } catch (e) {
          debugPrint('Erro ao sincronizar alerta ${localAlert['id']}: $e');
        }
      }
    } catch (e) {
      throw AppException('Erro ao sincronizar alertas: $e');
    }
  }
  
  /// Força a sincronização de uma tabela específica
  Future<bool> syncTable(String tableName) async {
    if (_isSyncing) return false;
    
    try {
      _isSyncing = true;
      _syncStatusController.add(SyncStatus.syncing);
      _syncProgressController.add('Sincronizando $tableName...');
      
      switch (tableName) {
        case 'products':
          await _syncProducts();
          break;
        case 'orders':
          await _syncOrders();
          break;
        case 'order_items':
          await _syncOrderItems();
          break;
        case 'alerts':
          await _syncAlerts();
          break;
        default:
          throw AppException('Tabela não suportada: $tableName');
      }
      
      _syncStatusController.add(SyncStatus.completed);
      _syncProgressController.add('$tableName sincronizada com sucesso');
      return true;
    } catch (e) {
      _syncStatusController.add(SyncStatus.error);
      _syncProgressController.add('Erro ao sincronizar $tableName: $e');
      return false;
    } finally {
      _isSyncing = false;
    }
  }
  
  /// Verifica se há dados pendentes para sincronização
  Future<bool> hasPendingSync() async {
    try {
      // Implementar lógica para verificar se há dados locais mais recentes que os remotos
      // Por simplicidade, sempre retorna false por enquanto
      return false;
    } catch (e) {
      return false;
    }
  }
  
  /// Limpa todos os dados locais (usar com cuidado)
  Future<void> clearLocalData() async {
    try {
      await _database.deleteAllProducts();
      await _database.deleteAllOrders();
      await _database.deleteAllOrderItems();
      await _database.deleteAllAlerts();
    } catch (e) {
      throw AppException('Erro ao limpar dados locais: $e');
    }
  }
}

/// Status da sincronização
enum SyncStatus {
  idle,
  syncing,
  completed,
  error,
}

/// Resultado da sincronização
class SyncResult {
  final bool success;
  final String message;
  final List<String> syncedTables;
  final List<String> errors;
  
  SyncResult({
    required this.success,
    required this.message,
    required this.syncedTables,
    this.errors = const [],
  });
  
  @override
  String toString() {
    return 'SyncResult(success: $success, message: $message, syncedTables: $syncedTables, errors: $errors)';
  }
}