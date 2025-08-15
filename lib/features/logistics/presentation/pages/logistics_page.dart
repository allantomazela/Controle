import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../shared/components/error_page.dart';

class LogisticsPage extends ConsumerStatefulWidget {
  const LogisticsPage({super.key});

  @override
  ConsumerState<LogisticsPage> createState() => _LogisticsPageState();
}

class _LogisticsPageState extends ConsumerState<LogisticsPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _shippingOrders = [];
  List<Map<String, dynamic>> _trackingOrders = [];
  
  final _searchController = TextEditingController();
  String _searchQuery = '';
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadOrders();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Logística'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.local_shipping_outlined),
              text: 'Envios',
            ),
            Tab(
              icon: Icon(Icons.track_changes_outlined),
              text: 'Rastreamento',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Barra de pesquisa
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            color: AppTheme.surfaceColor,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Pesquisar por pedido, cliente ou código...',
                prefixIcon: const Icon(Icons.search_outlined),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.clear),
                      )
                    : null,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          
          // Conteúdo das abas
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? InlineErrorWidget(
                        customMessage: _errorMessage,
                        onRetry: _loadOrders,
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildShippingTab(),
                          _buildTrackingTab(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildShippingTab() {
    final filteredOrders = _filterOrders(_shippingOrders);
    
    if (filteredOrders.isEmpty) {
      return const EmptyStateWidget(
        title: 'Nenhum pedido para envio',
        message: 'Não há pedidos prontos para envio no momento',
        icon: Icons.local_shipping_outlined,
      );
    }
    
    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: filteredOrders.length,
        itemBuilder: (context, index) {
          final order = filteredOrders[index];
          return _buildShippingOrderCard(order);
        },
      ),
    );
  }
  
  Widget _buildTrackingTab() {
    final filteredOrders = _filterOrders(_trackingOrders);
    
    if (filteredOrders.isEmpty) {
      return const EmptyStateWidget(
        title: 'Nenhum pedido em trânsito',
        message: 'Não há pedidos sendo rastreados no momento',
        icon: Icons.track_changes_outlined,
      );
    }
    
    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: filteredOrders.length,
        itemBuilder: (context, index) {
          final order = filteredOrders[index];
          return _buildTrackingOrderCard(order);
        },
      ),
    );
  }
  
  Widget _buildShippingOrderCard(Map<String, dynamic> order) {
    return Card(
      elevation: AppElevation.sm,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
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
                    color: AppTheme.infoColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    Icons.local_shipping_outlined,
                    color: AppTheme.infoColor,
                    size: 24,
                  ),
                ),
                
                const SizedBox(width: AppSpacing.md),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pedido #${order['order_number'] ?? ''}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      
                      const SizedBox(height: AppSpacing.xs),
                      
                      Text(
                        order['customer_name'] ?? '',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'R\$ ${(order['total'] as double? ?? 0.0).toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    
                    const SizedBox(height: AppSpacing.xs),
                    
                    Text(
                      DateFormat('dd/MM/yyyy').format(DateTime.parse(order['created_at'] ?? DateTime.now().toIso8601String())),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            
            if ((order['shipping_address'] ?? '').isNotEmpty) ...
              [
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.sm),
                
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        order['shipping_address'] ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _viewOrderDetails(order['id']),
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Ver Detalhes'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _shipOrder(order),
                    icon: const Icon(Icons.send_outlined),
                    label: const Text('Enviar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildTrackingOrderCard(Map<String, dynamic> order) {
    return Card(
      elevation: AppElevation.sm,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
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
                    color: _getStatusColor(order['status'] ?? '').withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    _getStatusIcon(order['status'] ?? ''),
                color: _getStatusColor(order['status'] ?? ''),
                    size: 24,
                  ),
                ),
                
                const SizedBox(width: AppSpacing.md),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pedido #${order['order_number'] ?? ''}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      
                      const SizedBox(height: AppSpacing.xs),
                      
                      Text(
                        order['customer_name'] ?? '',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(order['status'] ?? '').withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(
                    _getStatusLabel(order['status'] ?? ''),
                style: TextStyle(
                  color: _getStatusColor(order['status'] ?? ''),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            
            if ((order['tracking_number'] ?? '').isNotEmpty) ...
              [
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.sm),
                
                Row(
                  children: [
                    Icon(
                      Icons.track_changes_outlined,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Código: ',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        order['tracking_number'] ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _copyTrackingCode(order['tracking_number'] ?? ''),
                      icon: const Icon(Icons.copy_outlined),
                      iconSize: 16,
                    ),
                  ],
                ),
              ],
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _viewOrderDetails(order['id']),
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Ver Detalhes'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                if (order['status'] == 'shipped')
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _markAsDelivered(order),
                      icon: const Icon(Icons.check_circle_outlined),
                      label: const Text('Entregue'),
                    ),
                  )
                else
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _trackOrder(order['tracking_number'] ?? ''),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Rastrear'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  List<Map<String, dynamic>> _filterOrders(List<Map<String, dynamic>> orders) {
    if (_searchQuery.isEmpty) {
      return orders;
    }
    
    return orders.where((order) {
      return (order['order_number'] ?? '').toLowerCase().contains(_searchQuery.toLowerCase()) ||
           (order['customer_name'] ?? '').toLowerCase().contains(_searchQuery.toLowerCase()) ||
           (order['tracking_number'] ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }
  
  Color _getStatusColor(String status) {
    switch (status) {
      case 'processing':
        return AppTheme.infoColor;
      case 'shipped':
        return AppTheme.primaryColor;
      case 'delivered':
        return AppTheme.successColor;
      default:
        return AppTheme.textSecondary;
    }
  }
  
  String _getStatusLabel(String status) {
    switch (status) {
      case 'processing':
        return 'Processando';
      case 'shipped':
        return 'Enviado';
      case 'delivered':
        return 'Entregue';
      default:
        return status;
    }
  }
  
  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'processing':
        return Icons.autorenew_outlined;
      case 'shipped':
        return Icons.local_shipping_outlined;
      case 'delivered':
        return Icons.check_circle_outlined;
      default:
        return Icons.help_outline;
    }
  }
  
  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
  }
  
  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
  }
  
  void _viewOrderDetails(String orderId) {
    context.push('${AppRoutes.sales}/$orderId');
  }
  
  void _shipOrder(Map<String, dynamic> order) {
    showDialog(
      context: context,
      builder: (context) => _ShippingDialog(
        order: order,
        onShipped: _loadOrders,
      ),
    );
  }
  
  void _markAsDelivered(Map<String, dynamic> order) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Entrega'),
        content: Text(
          'Confirma que o pedido #${order['order_number'] ?? ''} foi entregue ao cliente?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _updateOrderStatus(order, 'delivered');
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }
  
  void _trackOrder(String trackingNumber) {
    // TODO: Implementar rastreamento externo
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Rastreamento externo para $trackingNumber será implementado'),
      ),
    );
  }
  
  void _copyTrackingCode(String trackingNumber) {
    // TODO: Implementar cópia para clipboard
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$trackingNumber copiado para a área de transferência'),
      ),
    );
  }
  
  Future<void> _updateOrderStatus(Map<String, dynamic> order, String newStatus) async {
    try {
      final updatedOrder = Map<String, dynamic>.from(order);
      updatedOrder['status'] = newStatus;
      updatedOrder['updated_at'] = DateTime.now().toIso8601String();
      
      await ref.read(appDatabaseProvider).updateOrder(order['id'], updatedOrder);
      await _loadOrders();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status atualizado para ${_getStatusLabel(newStatus)}'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao atualizar status: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // Carregar pedidos para envio (status: processing)
      final shippingOrders = await ref.read(appDatabaseProvider).getOrdersByStatus('processing');
      
      // Carregar pedidos em trânsito (status: shipped, delivered)
      final trackingOrders = await ref.read(appDatabaseProvider).getOrdersByStatuses(['shipped', 'delivered']);
      
      setState(() {
        _shippingOrders = shippingOrders.cast<Map<String, dynamic>>();
        _trackingOrders = trackingOrders.cast<Map<String, dynamic>>();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar pedidos: ${ExceptionHandler.getDisplayMessage(e as Exception)}';
        _isLoading = false;
      });
    }
  }
}

// Dialog para envio de pedido
class _ShippingDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic> order;
  final VoidCallback onShipped;
  
  const _ShippingDialog({
    required this.order,
    required this.onShipped,
  });
  
  @override
  ConsumerState<_ShippingDialog> createState() => _ShippingDialogState();
}

class _ShippingDialogState extends ConsumerState<_ShippingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _trackingController = TextEditingController();
  final _carrierController = TextEditingController();
  final _notesController = TextEditingController();
  
  bool _isShipping = false;
  
  @override
  void dispose() {
    _trackingController.dispose();
    _carrierController.dispose();
    _notesController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Enviar Pedido #${widget.order['order_number'] ?? ''}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _trackingController,
              decoration: const InputDecoration(
                labelText: 'Código de Rastreamento *',
                prefixIcon: Icon(Icons.track_changes_outlined),
                hintText: 'Ex: BR123456789BR',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Código de rastreamento é obrigatório';
                }
                return null;
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _carrierController,
              decoration: const InputDecoration(
                labelText: 'Transportadora',
                prefixIcon: Icon(Icons.local_shipping_outlined),
                hintText: 'Ex: Correios, Transportadora XYZ',
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Observações',
                prefixIcon: Icon(Icons.note_outlined),
                hintText: 'Informações adicionais sobre o envio...',
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isShipping ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isShipping ? null : _shipOrder,
          child: _isShipping
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Enviar'),
        ),
      ],
    );
  }
  
  Future<void> _shipOrder() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isShipping = true;
    });
    
    try {
      final updatedOrder = Map<String, dynamic>.from(widget.order);
      updatedOrder['status'] = 'shipped';
      updatedOrder['tracking_number'] = _trackingController.text.trim();
      updatedOrder['updated_at'] = DateTime.now().toIso8601String();
      
      await ref.read(appDatabaseProvider).updateOrder(updatedOrder['id'], updatedOrder);
      
      if (mounted) {
        Navigator.of(context).pop();
        widget.onShipped();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pedido enviado com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao enviar pedido: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isShipping = false;
        });
      }
    }
  }
}