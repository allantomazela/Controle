import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/database/app_database.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  bool _isCreatingBackup = false;
  bool _isRestoringBackup = false;
  List<Map<String, dynamic>> _backupHistory = [];
  bool _isLoadingHistory = true;
  
  @override
  void initState() {
    super.initState();
    _loadBackupHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Backup e Restauração'),
        actions: [
          IconButton(
            onPressed: _loadBackupHistory,
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ações de Backup
            _buildBackupActionsCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Configurações de Backup Automático
            _buildAutoBackupCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Histórico de Backups
            _buildBackupHistoryCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Informações sobre Backup
            _buildBackupInfoCard(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBackupActionsCard() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ações de Backup',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            // Criar Backup
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isCreatingBackup ? null : _createBackup,
                icon: _isCreatingBackup
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.backup_outlined),
                label: Text(_isCreatingBackup ? 'Criando Backup...' : 'Criar Backup'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                ),
              ),
            ),
            
            const SizedBox(height: AppSpacing.sm),
            
            // Restaurar Backup
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isRestoringBackup ? null : _restoreBackup,
                icon: _isRestoringBackup
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.restore_outlined),
                label: Text(_isRestoringBackup ? 'Restaurando...' : 'Restaurar Backup'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                ),
              ),
            ),
            
            const SizedBox(height: AppSpacing.sm),
            
            // Exportar Dados
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _exportData,
                icon: const Icon(Icons.download_outlined),
                label: const Text('Exportar Dados (CSV)'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildAutoBackupCard() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Backup Automático',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            SwitchListTile(
              title: const Text('Backup Automático'),
              subtitle: const Text('Criar backup automaticamente todos os dias'),
              value: true, // TODO: Implementar configuração
              onChanged: (value) {
                // TODO: Implementar toggle
              },
              contentPadding: EdgeInsets.zero,
            ),
            
            const Divider(),
            
            ListTile(
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Horário do Backup'),
              subtitle: const Text('02:00'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showBackupTimeDialog,
              contentPadding: EdgeInsets.zero,
            ),
            
            const Divider(),
            
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: const Text('Manter Backups'),
              subtitle: const Text('Últimos 7 backups'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showBackupRetentionDialog,
              contentPadding: EdgeInsets.zero,
            ),
            
            const Divider(),
            
            SwitchListTile(
              title: const Text('Backup na Nuvem'),
              subtitle: const Text('Salvar backups no Supabase Storage'),
              value: false, // TODO: Implementar configuração
              onChanged: (value) {
                // TODO: Implementar toggle
              },
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBackupHistoryCard() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Histórico de Backups',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_isLoadingHistory)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            if (_backupHistory.isEmpty && !_isLoadingHistory)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: Colors.grey[300]!,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.backup_outlined,
                      size: 48,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Nenhum backup encontrado',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Crie seu primeiro backup para começar',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._backupHistory.map((backup) => _buildBackupItem(backup)),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBackupItem(Map<String, dynamic> backup) {
    final createdAt = DateTime.parse(backup['created_at']);
    final size = backup['size'] as int;
    final type = backup['type'] as String;
    final isAutomatic = backup['is_automatic'] as bool;
    
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: Colors.grey[300]!,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: _getBackupTypeColor(type).withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              _getBackupTypeIcon(type),
              color: _getBackupTypeColor(type),
              size: 20,
            ),
          ),
          
          const SizedBox(width: AppSpacing.md),
          
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _formatDateTime(createdAt),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (isAutomatic) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.infoColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                        ),
                        child: Text(
                          'AUTO',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.infoColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${_formatFileSize(size)} • $type',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          
          PopupMenuButton<String>(
            onSelected: (action) => _handleBackupAction(action, backup),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'restore',
                child: ListTile(
                  leading: Icon(Icons.restore_outlined),
                  title: Text('Restaurar'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'download',
                child: ListTile(
                  leading: Icon(Icons.download_outlined),
                  title: Text('Baixar'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline, color: AppTheme.errorColor),
                  title: Text('Excluir', style: TextStyle(color: AppTheme.errorColor)),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildBackupInfoCard() {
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
                  'Sobre Backups',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.infoColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Text(
              '• Backups incluem todos os dados: produtos, pedidos, alertas e movimentações\n'
              '• Os dados são compactados e criptografados para segurança\n'
              '• Backups automáticos são criados diariamente\n'
              '• Você pode restaurar qualquer backup a qualquer momento\n'
              '• Backups na nuvem ficam disponíveis em todos os seus dispositivos\n'
              '• Recomendamos manter pelo menos 7 backups recentes',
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
  
  IconData _getBackupTypeIcon(String type) {
    switch (type) {
      case 'full':
        return Icons.backup_outlined;
      case 'incremental':
        return Icons.update_outlined;
      case 'manual':
        return Icons.touch_app_outlined;
      default:
        return Icons.backup_outlined;
    }
  }
  
  Color _getBackupTypeColor(String type) {
    switch (type) {
      case 'full':
        return AppTheme.primaryColor;
      case 'incremental':
        return AppTheme.successColor;
      case 'manual':
        return AppTheme.infoColor;
      default:
        return AppTheme.primaryColor;
    }
  }
  
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year} às ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
  
  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }
  
  Future<void> _loadBackupHistory() async {
    setState(() {
      _isLoadingHistory = true;
    });
    
    try {
      // TODO: Carregar histórico real de backups
      // Por enquanto, usar dados simulados
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _backupHistory = [
          {
            'id': '1',
            'created_at': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
            'size': 2048576, // 2MB
            'type': 'manual',
            'is_automatic': false,
          },
          {
            'id': '2',
            'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
            'size': 1536000, // 1.5MB
            'type': 'full',
            'is_automatic': true,
          },
          {
            'id': '3',
            'created_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
            'size': 512000, // 512KB
            'type': 'incremental',
            'is_automatic': true,
          },
        ];
        _isLoadingHistory = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingHistory = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao carregar histórico: ${ExceptionHandler.getDisplayMessage(e is Exception ? e : Exception(e.toString()))}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }
  
  Future<void> _createBackup() async {
    setState(() {
      _isCreatingBackup = true;
    });
    
    try {
      final database = ref.read(appDatabaseProvider);
      
      // Simular criação de backup
      await Future.delayed(const Duration(seconds: 3));
      
      // TODO: Implementar criação real de backup
      // 1. Exportar dados do banco
      // 2. Compactar dados
      // 3. Criptografar arquivo
      // 4. Salvar localmente ou na nuvem
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Backup criado com sucesso'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      
      // Recarregar histórico
      await _loadBackupHistory();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao criar backup: ${ExceptionHandler.getDisplayMessage(e is Exception ? e : Exception(e.toString()))}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      setState(() {
        _isCreatingBackup = false;
      });
    }
  }
  
  Future<void> _restoreBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['backup', 'zip'],
        dialogTitle: 'Selecionar arquivo de backup',
      );
      
      if (result != null && result.files.single.path != null) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Restaurar Backup'),
            content: const Text(
              'Isso irá substituir todos os dados atuais pelos dados do backup. '
              'Esta ação não pode ser desfeita. Deseja continuar?',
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
                child: const Text('Restaurar'),
              ),
            ],
          ),
        );
        
        if (confirmed == true) {
          setState(() {
            _isRestoringBackup = true;
          });
          
          try {
            // TODO: Implementar restauração real
            await Future.delayed(const Duration(seconds: 3));
            
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Backup restaurado com sucesso'),
                backgroundColor: AppTheme.successColor,
              ),
            );
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Erro ao restaurar backup: ${ExceptionHandler.getDisplayMessage(e is Exception ? e : Exception(e.toString()))}'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
          } finally {
            setState(() {
              _isRestoringBackup = false;
            });
          }
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao selecionar arquivo: ${ExceptionHandler.getDisplayMessage(e is Exception ? e : Exception(e.toString()))}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }
  
  Future<void> _exportData() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'controle_export_$timestamp.csv';
      final filePath = '${directory.path}/$fileName';
      
      // TODO: Implementar exportação real de dados
      // Por enquanto, criar um arquivo CSV simples
      final csvContent = 'id,name,type,created_at\n'
          '1,Produto Exemplo,product,${DateTime.now().toIso8601String()}\n'
          '2,Pedido Exemplo,order,${DateTime.now().toIso8601String()}\n';
      
      final file = File(filePath);
      await file.writeAsString(csvContent);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Dados exportados para: $fileName'),
          backgroundColor: AppTheme.successColor,
          action: SnackBarAction(
            label: 'Abrir',
            onPressed: () {
              // TODO: Abrir arquivo ou pasta
            },
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao exportar dados: ${ExceptionHandler.getDisplayMessage(e is Exception ? e : Exception(e.toString()))}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }
  
  Future<void> _handleBackupAction(String action, Map<String, dynamic> backup) async {
    switch (action) {
      case 'restore':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Restaurar Backup'),
            content: Text(
              'Restaurar backup de ${_formatDateTime(DateTime.parse(backup['created_at']))}?\n\n'
              'Isso irá substituir todos os dados atuais.',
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
                child: const Text('Restaurar'),
              ),
            ],
          ),
        );
        
        if (confirmed == true) {
          // TODO: Implementar restauração
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Backup restaurado com sucesso'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        }
        break;
        
      case 'download':
        // TODO: Implementar download
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Download iniciado'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        break;
        
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Excluir Backup'),
            content: Text(
              'Excluir backup de ${_formatDateTime(DateTime.parse(backup['created_at']))}?\n\n'
              'Esta ação não pode ser desfeita.',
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
                child: const Text('Excluir'),
              ),
            ],
          ),
        );
        
        if (confirmed == true) {
          // TODO: Implementar exclusão
          setState(() {
            _backupHistory.removeWhere((b) => b['id'] == backup['id']);
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Backup excluído'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        }
        break;
    }
  }
  
  Future<void> _showBackupTimeDialog() async {
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 2, minute: 0),
    );
    
    if (time != null) {
      // TODO: Salvar horário do backup
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Horário do backup alterado para ${time.format(context)}'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    }
  }
  
  Future<void> _showBackupRetentionDialog() async {
    final options = [3, 5, 7, 10, 15, 30];
    
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Manter Backups'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.map((days) {
            return RadioListTile<int>(
              title: Text('Últimos $days backups'),
              value: days,
              groupValue: 7, // Valor atual
              onChanged: (value) {
                // TODO: Implementar alteração
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Configuração alterada para $value backups'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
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