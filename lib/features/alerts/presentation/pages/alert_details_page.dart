import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../shared/components/error_page.dart';

class AlertDetailsPage extends ConsumerStatefulWidget {
  final String alertId;
  
  const AlertDetailsPage({
    super.key,
    required this.alertId,
  });

  @override
  ConsumerState<AlertDetailsPage> createState() => _AlertDetailsPageState();
}

class _AlertDetailsPageState extends ConsumerState<AlertDetailsPage> {
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _alert;
  Map<String, dynamic>? _relatedProduct;
  Map<String, dynamic>? _relatedOrder;
  
  @override
  void initState() {
    super.initState();
    _loadAlertDetails();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Detalhes do Alerta'),
        actions: [
          if (_alert != null && !(_alert!['is_read'] ?? false))
            IconButton(
              onPressed: _markAsRead,
              icon: const Icon(Icons.mark_email_read_outlined),
              tooltip: 'Marcar como lido',
            ),
          if (_alert != null && (_alert!['is_actionable'] ?? false))
            IconButton(
              onPressed: _performAction,
              icon: const Icon(Icons.play_arrow_outlined),
              tooltip: 'Executar ação',
            ),
          PopupMenuButton<String>(
            onSelected: _onMenuSelected,
            itemBuilder: (context) => [
              if (_alert != null && !(_alert!['is_read'] ?? false))
                const PopupMenuItem(
                  value: 'mark_read',
                  child: ListTile(
                    leading: Icon(Icons.mark_email_read_outlined),
                    title: Text('Marcar como lido'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              if (_alert != null && (_alert!['is_read'] ?? false))
                const PopupMenuItem(
                  value: 'mark_unread',
                  child: ListTile(
                    leading: Icon(Icons.mark_email_unread_outlined),
                    title: Text('Marcar como não lido'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outlined, color: Colors.red),
                  title: Text('Excluir alerta', style: TextStyle(color: Colors.red)),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? ErrorPage(
                  customMessage: _errorMessage!,
                  onRetry: _loadAlertDetails,
                )
              : _alert == null
                  ? const Center(
                      child: Text(
                        'Alerta não encontrado',
                        style: TextStyle(fontSize: 16),
                      ),
                    )
                  : _buildAlertContent(),
    );
  }
  
  Widget _buildAlertContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabeçalho do alerta
          _buildAlertHeader(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Conteúdo principal
          _buildAlertBody(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Informações relacionadas
          if (_relatedProduct != null || _relatedOrder != null)
            _buildRelatedInfo(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Metadados
          _buildMetadata(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Ações
          if (_alert!['is_actionable'] ?? false)
            _buildActionButtons(),
        ],
      ),
    );
  }
  
  Widget _buildAlertHeader() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: _getSeverityColor(_alert!['severity'] ?? '').withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    _getAlertIcon(_alert!['type'] ?? ''),
                    color: _getSeverityColor(_alert!['severity'] ?? ''),
                    size: 24,
                  ),
                ),
                
                const SizedBox(width: AppSpacing.md),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _alert!['title'] ?? '',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      
                      const SizedBox(height: AppSpacing.xs),
                      
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: _getSeverityColor(_alert!['severity'] ?? '').withOpacity(0.1),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Text(
                              _getSeverityLabel(_alert!['severity'] ?? ''),
                              style: TextStyle(
                                color: _getSeverityColor(_alert!['severity'] ?? ''),
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          
                          const SizedBox(width: AppSpacing.sm),
                          
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: _getTypeColor(_alert!['type'] ?? '').withOpacity(0.1),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Text(
                              _getTypeLabel(_alert!['type'] ?? ''),
                              style: TextStyle(
                                color: _getTypeColor(_alert!['type'] ?? ''),
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!(_alert!['is_read'] ?? false))
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    
                    const SizedBox(height: AppSpacing.xs),
                    
                    Text(
                      DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(_alert!['created_at'] ?? DateTime.now().toIso8601String())),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildAlertBody() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Descrição',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Text(
              _alert!['message'] ?? '',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            
            if ((_alert!['error_code'] ?? '').isNotEmpty || (_alert!['error_details'] ?? '').isNotEmpty) ...
              [
                const SizedBox(height: AppSpacing.lg),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                
                Text(
                  'Detalhes Técnicos',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                
                const SizedBox(height: AppSpacing.md),
                
                if ((_alert!['error_code'] ?? '').isNotEmpty)
                  _buildInfoRow('Código do Erro', _alert!['error_code'] ?? ''),
                
                if ((_alert!['error_details'] ?? '').isNotEmpty)
                  _buildInfoRow('Detalhes', _alert!['error_details'] ?? ''),
              ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildRelatedInfo() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informações Relacionadas',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            if (_relatedProduct != null) ...
              [
                _buildInfoRow('Produto', _relatedProduct!['name'] ?? ''),
                _buildInfoRow('SKU', _relatedProduct!['sku'] ?? ''),
                _buildInfoRow('Estoque Atual', '${_relatedProduct!['current_stock'] ?? 0} unidades'),
                _buildInfoRow('Estoque Mínimo', '${_relatedProduct!['minimum_stock'] ?? 0} unidades'),
              ],
            
            if (_relatedOrder != null) ...
              [
                _buildInfoRow('Pedido', '#${_relatedOrder!['order_number'] ?? ''}'),
                _buildInfoRow('Cliente', _relatedOrder!['customer_name'] ?? ''),
                _buildInfoRow('Status', _getOrderStatusLabel(_relatedOrder!['status'] ?? '')),
                _buildInfoRow('Total', 'R\$ ${(_relatedOrder!['total'] ?? 0.0).toStringAsFixed(2)}'),
              ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildMetadata() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informações do Sistema',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            _buildInfoRow('ID do Alerta', _alert!['id'] ?? ''),
            _buildInfoRow('Criado em', DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.parse(_alert!['created_at'] ?? DateTime.now().toIso8601String()))),
            _buildInfoRow('Atualizado em', DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.parse(_alert!['updated_at'] ?? DateTime.now().toIso8601String()))),
            
            if (_alert!['expires_at'] != null)
              _buildInfoRow('Expira em', DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(_alert!['expires_at']))),
            
            if (_alert!['auto_resolved_at'] != null)
              _buildInfoRow('Resolvido automaticamente em', DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(_alert!['auto_resolved_at']))),
            
            if ((_alert!['metadata'] ?? '').isNotEmpty)
              _buildInfoRow('Metadados', _alert!['metadata'] ?? ''),
          ],
        ),
      ),
    );
  }
  
  Widget _buildActionButtons() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ações Disponíveis',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            if ((_alert!['action_url'] ?? '').isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _performAction,
                  icon: const Icon(Icons.play_arrow_outlined),
                  label: const Text('Executar Ação Principal'),
                ),
              ),
            
            const SizedBox(height: AppSpacing.sm),
            
            Row(
              children: [
                if (_relatedProduct != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _navigateToProduct(_relatedProduct!['id'] ?? ''),
                      icon: const Icon(Icons.inventory_outlined),
                      label: const Text('Ver Produto'),
                    ),
                  ),
                
                if (_relatedProduct != null && _relatedOrder != null)
                  const SizedBox(width: AppSpacing.sm),
                
                if (_relatedOrder != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _navigateToOrder(_relatedOrder!['id'] ?? ''),
                      icon: const Icon(Icons.receipt_outlined),
                      label: const Text('Ver Pedido'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
  
  Color _getSeverityColor(String severity) {
    switch (severity) {
      case 'low':
        return AppTheme.infoColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'high':
        return AppTheme.errorColor;
      case 'critical':
        return Colors.red.shade800;
      default:
        return AppTheme.textSecondary;
    }
  }
  
  Color _getTypeColor(String type) {
    switch (type) {
      case 'stock':
        return AppTheme.warningColor;
      case 'order':
        return AppTheme.infoColor;
      case 'system':
        return AppTheme.errorColor;
      case 'security':
        return Colors.red.shade800;
      default:
        return AppTheme.primaryColor;
    }
  }
  
  String _getSeverityLabel(String severity) {
    switch (severity) {
      case 'low':
        return 'Baixa';
      case 'medium':
        return 'Média';
      case 'high':
        return 'Alta';
      case 'critical':
        return 'Crítica';
      default:
        return severity;
    }
  }
  
  String _getTypeLabel(String type) {
    switch (type) {
      case 'stock':
        return 'Estoque';
      case 'order':
        return 'Pedido';
      case 'system':
        return 'Sistema';
      case 'security':
        return 'Segurança';
      default:
        return type;
    }
  }
  
  String _getOrderStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Pendente';
      case 'processing':
        return 'Processando';
      case 'shipped':
        return 'Enviado';
      case 'delivered':
        return 'Entregue';
      case 'cancelled':
        return 'Cancelado';
      default:
        return status;
    }
  }
  
  IconData _getAlertIcon(String type) {
    switch (type) {
      case 'stock':
        return Icons.inventory_outlined;
      case 'order':
        return Icons.receipt_outlined;
      case 'system':
        return Icons.error_outline;
      case 'security':
        return Icons.security_outlined;
      default:
        return Icons.notification_important_outlined;
    }
  }
  
  void _onMenuSelected(String value) {
    switch (value) {
      case 'mark_read':
        _markAsRead();
        break;
      case 'mark_unread':
        _markAsUnread();
        break;
      case 'delete':
        _deleteAlert();
        break;
    }
  }
  
  void _markAsRead() async {
    if (_alert == null || (_alert!['is_read'] ?? false)) return;
    
    try {

      final updatedAlert = Map<String, dynamic>.from(_alert!);
      updatedAlert['is_read'] = true;
      updatedAlert['updated_at'] = DateTime.now().toIso8601String();
      
      // TODO: Implementar atualização de alerta via Supabase
      // await supabase.from('alerts').update(updatedAlert).eq('id', widget.alertId);
      
      setState(() {
        _alert = updatedAlert;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alerta marcado como lido'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao marcar como lido: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  void _markAsUnread() async {
    if (_alert == null || !(_alert!['is_read'] ?? false)) return;
    
    try {

      final updatedAlert = Map<String, dynamic>.from(_alert!);
      updatedAlert['is_read'] = false;
      updatedAlert['updated_at'] = DateTime.now().toIso8601String();
      
      await ref.read(appDatabaseProvider).updateAlert(_alert!['id'], updatedAlert);
      
      setState(() {
        _alert = updatedAlert;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alerta marcado como não lido'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao marcar como não lido: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  void _deleteAlert() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Alerta'),
        content: const Text(
          'Tem certeza que deseja excluir este alerta? Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _performDeleteAlert();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _performDeleteAlert() async {
    try {
      // TODO: Implementar exclusão de alerta via Supabase
      // await supabase.from('alerts').delete().eq('id', widget.alertId);
      
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alerta excluído com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao excluir alerta: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  void _performAction() {
    // TODO: Implementar execução de ações específicas
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Execução de ações será implementada'),
      ),
    );
  }
  
  void _navigateToProduct(String productId) {
    context.push('${AppRoutes.inventory}/$productId');
  }
  
  void _navigateToOrder(String orderId) {
    context.push('${AppRoutes.sales}/$orderId');
  }
  
  Future<void> _loadAlertDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // TODO: Implementar busca de alerta via Supabase
      // final alert = await supabase.from('alerts').select().eq('id', widget.alertId).single();
      final alert = null; // Temporário até implementar Supabase
      
      if (alert == null) {
        setState(() {
          _alert = null;
          _isLoading = false;
        });
        return;
      }
      
      // Carregar informações relacionadas
      Map<String, dynamic>? relatedProduct;
      Map<String, dynamic>? relatedOrder;
      
      if (alert['related_entity_type'] == 'product' && alert['related_entity_id'] != null && alert['related_entity_id'].isNotEmpty) {
        // TODO: Implementar busca de produto via Supabase
        // relatedProduct = await supabase.from('products').select().eq('id', alert['related_entity_id']).single();
      }
      
      if (alert['related_entity_type'] == 'order' && alert['related_entity_id'] != null && alert['related_entity_id'].isNotEmpty) {
        // TODO: Implementar busca de pedido via Supabase
        // relatedOrder = await supabase.from('orders').select().eq('id', alert['related_entity_id']).single();
      }
      
      setState(() {
        _alert = alert;
        _relatedProduct = relatedProduct;
        _relatedOrder = relatedOrder;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar detalhes do alerta: ${ExceptionHandler.getDisplayMessage(e as Exception)}';
        _isLoading = false;
      });
    }
  }
}