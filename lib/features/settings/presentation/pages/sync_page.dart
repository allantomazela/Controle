import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/errors/app_exceptions.dart';

class SyncPage extends ConsumerStatefulWidget {
  const SyncPage({super.key});

  @override
  ConsumerState<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends ConsumerState<SyncPage> {
  bool _isAutoSyncEnabled = true;
  bool _isSyncing = false;
  DateTime? _lastSyncTime;
  String? _syncStatus;
  Map<String, dynamic> _syncStats = {};
  
  @override
  void initState() {
    super.initState();
    _loadSyncSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Sincronização'),
        actions: [
          IconButton(
            onPressed: _isSyncing ? null : _performManualSync,
            icon: _isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            tooltip: 'Sincronizar agora',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status da Sincronização
            _buildSyncStatusCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Configurações de Sincronização
            _buildSyncSettingsCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Estatísticas de Sincronização
            _buildSyncStatsCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Ações de Sincronização
            _buildSyncActionsCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Informações sobre Sincronização
            _buildSyncInfoCard(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSyncStatusCard() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _getSyncStatusIcon(),
                  color: _getSyncStatusColor(),
                  size: 24,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Status da Sincronização',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: _getSyncStatusColor().withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: _getSyncStatusColor().withOpacity(0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getSyncStatusText(),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: _getSyncStatusColor(),
                    ),
                  ),
                  
                  if (_lastSyncTime != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Última sincronização: ${_formatDateTime(_lastSyncTime!)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                  
                  if (_syncStatus != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _syncStatus!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSyncSettingsCard() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Configurações',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            SwitchListTile(
              title: const Text('Sincronização Automática'),
              subtitle: const Text('Sincronizar dados automaticamente quando conectado à internet'),
              value: _isAutoSyncEnabled,
              onChanged: _toggleAutoSync,
              contentPadding: EdgeInsets.zero,
            ),
            
            const Divider(),
            
            ListTile(
              leading: const Icon(Icons.wifi_outlined),
              title: const Text('Sincronizar apenas via Wi-Fi'),
              subtitle: const Text('Economizar dados móveis'),
              trailing: Switch(
                value: false, // TODO: Implementar configuração
                onChanged: (value) {
                  // TODO: Implementar toggle
                },
              ),
              contentPadding: EdgeInsets.zero,
            ),
            
            const Divider(),
            
            ListTile(
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Intervalo de Sincronização'),
              subtitle: const Text('A cada 30 minutos'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showSyncIntervalDialog,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSyncStatsCard() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Estatísticas',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Produtos',
                    _syncStats['products']?.toString() ?? '0',
                    Icons.inventory_2_outlined,
                    AppTheme.primaryColor,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Pedidos',
                    _syncStats['orders']?.toString() ?? '0',
                    Icons.shopping_cart_outlined,
                    AppTheme.successColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Alertas',
                    _syncStats['alerts']?.toString() ?? '0',
                    Icons.warning_outlined,
                    AppTheme.warningColor,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Movimentos',
                    _syncStats['movements']?.toString() ?? '0',
                    Icons.swap_horiz_outlined,
                    AppTheme.infoColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSyncActionsCard() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ações',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSyncing ? null : _performManualSync,
                icon: _isSyncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.sync),
                label: Text(_isSyncing ? 'Sincronizando...' : 'Sincronizar Agora'),
              ),
            ),
            
            const SizedBox(height: AppSpacing.sm),
            
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _forceSyncAll,
                icon: const Icon(Icons.cloud_sync_outlined),
                label: const Text('Sincronização Completa'),
              ),
            ),
            
            const SizedBox(height: AppSpacing.sm),
            
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _clearSyncData,
                icon: const Icon(Icons.clear_all_outlined),
                label: const Text('Limpar Dados de Sincronização'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorColor,
                  side: BorderSide(color: AppTheme.errorColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSyncInfoCard() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: AppTheme.infoColor,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Sobre a Sincronização',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.infoColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Text(
              '• A sincronização mantém seus dados atualizados entre dispositivos\n'
              '• Dados são criptografados durante a transmissão\n'
              '• A sincronização automática ocorre em segundo plano\n'
              '• Você pode sincronizar manualmente a qualquer momento\n'
              '• Conflitos de dados são resolvidos automaticamente',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  IconData _getSyncStatusIcon() {
    if (_isSyncing) return Icons.sync;
    if (_lastSyncTime == null) return Icons.sync_disabled;
    return Icons.sync_outlined;
  }
  
  Color _getSyncStatusColor() {
    if (_isSyncing) return AppTheme.infoColor;
    if (_lastSyncTime == null) return AppTheme.errorColor;
    return AppTheme.successColor;
  }
  
  String _getSyncStatusText() {
    if (_isSyncing) return 'Sincronizando...';
    if (_lastSyncTime == null) return 'Nunca sincronizado';
    return 'Sincronizado';
  }
  
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inMinutes < 1) {
      return 'Agora mesmo';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minuto${difference.inMinutes > 1 ? 's' : ''} atrás';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hora${difference.inHours > 1 ? 's' : ''} atrás';
    } else {
      return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year} às ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }
  
  Future<void> _loadSyncSettings() async {
    try {
      // TODO: Carregar configurações de sincronização do banco local
      // Por enquanto, usar valores padrão
      setState(() {
        _lastSyncTime = DateTime.now().subtract(const Duration(minutes: 15));
        _syncStatus = 'Todos os dados estão atualizados';
        _syncStats = {
          'products': 150,
          'orders': 89,
          'alerts': 5,
          'movements': 234,
        };
      });
    } catch (e) {
      // Ignorar erros de carregamento por enquanto
    }
  }
  
  Future<void> _toggleAutoSync(bool value) async {
    setState(() {
      _isAutoSyncEnabled = value;
    });
    
    try {
      // TODO: Salvar configuração no banco local
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Sincronização automática ativada'
                : 'Sincronização automática desativada',
          ),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      setState(() {
        _isAutoSyncEnabled = !value; // Reverter em caso de erro
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao alterar configuração: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }
  
  Future<void> _performManualSync() async {
    setState(() {
      _isSyncing = true;
      _syncStatus = 'Iniciando sincronização...';
    });
    
    try {
      // Simular sincronização
      await Future.delayed(const Duration(seconds: 2));
      
      setState(() {
        _syncStatus = 'Sincronizando produtos...';
      });
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _syncStatus = 'Sincronizando pedidos...';
      });
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _syncStatus = 'Sincronizando alertas...';
      });
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _lastSyncTime = DateTime.now();
        _syncStatus = 'Sincronização concluída com sucesso';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sincronização concluída com sucesso'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      setState(() {
        _syncStatus = 'Erro na sincronização: ${ExceptionHandler.getDisplayMessage(e as Exception)}';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro na sincronização: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      setState(() {
        _isSyncing = false;
      });
    }
  }
  
  Future<void> _forceSyncAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sincronização Completa'),
        content: const Text(
          'Isso irá sincronizar todos os dados novamente. '
          'Pode levar alguns minutos. Deseja continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      await _performManualSync();
    }
  }
  
  Future<void> _clearSyncData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Limpar Dados de Sincronização'),
        content: const Text(
          'Isso irá remover todos os dados de sincronização locais. '
          'Os dados serão baixados novamente na próxima sincronização. '
          'Deseja continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Limpar'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      try {
        // TODO: Implementar limpeza de dados de sincronização
        
        setState(() {
          _lastSyncTime = null;
          _syncStatus = null;
          _syncStats = {};
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dados de sincronização limpos'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao limpar dados: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  Future<void> _showSyncIntervalDialog() async {
    final intervals = [
      {'label': '5 minutos', 'value': 5},
      {'label': '15 minutos', 'value': 15},
      {'label': '30 minutos', 'value': 30},
      {'label': '1 hora', 'value': 60},
      {'label': '2 horas', 'value': 120},
      {'label': '6 horas', 'value': 360},
    ];
    
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Intervalo de Sincronização'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: intervals.map((interval) {
            return RadioListTile<int>(
              title: Text(interval['label'] as String),
              value: interval['value'] as int,
              groupValue: 30, // Valor atual
              onChanged: (value) {
                // TODO: Implementar alteração do intervalo
                Navigator.of(context).pop();
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }
}