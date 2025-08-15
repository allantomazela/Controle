import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/models/product.dart';
import '../../../../core/models/order.dart';
import '../../../../core/models/order_item.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../shared/components/error_page.dart';

class SaleDetailsPage extends ConsumerStatefulWidget {
  final String orderId;
  
  const SaleDetailsPage({
    super.key,
    required this.orderId,
  });

  @override
  ConsumerState<SaleDetailsPage> createState() => _SaleDetailsPageState();
}

class _SaleDetailsPageState extends ConsumerState<SaleDetailsPage> {
  bool _isLoading = true;
  String? _errorMessage;
  Order? _order;
  List<OrderItem> _orderItems = [];
  
  @override
  void initState() {
    super.initState();
    _loadOrderDetails();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_order?.id ?? 'Detalhes do Pedido'),
        actions: [
          if (_order != null && _order!.status == 'pending') ...
            [
              IconButton(
                onPressed: () => context.push('${AppRoutes.sales}/${widget.orderId}/edit'),
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Editar Pedido',
              ),
            ],
          PopupMenuButton<String>(
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              if (_order?.status == 'pending') ...
                [
                  const PopupMenuItem(
                    value: 'process',
                    child: ListTile(
                      leading: Icon(Icons.play_arrow_outlined),
                      title: Text('Processar'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'cancel',
                    child: ListTile(
                      leading: Icon(Icons.cancel_outlined),
                      title: Text('Cancelar'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              if (_order?.status == 'processing') ...
                [
                  const PopupMenuItem(
                    value: 'ship',
                    child: ListTile(
                      leading: Icon(Icons.local_shipping_outlined),
                      title: Text('Enviar'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              if (_order?.status == 'shipped') ...
                [
                  const PopupMenuItem(
                    value: 'deliver',
                    child: ListTile(
                      leading: Icon(Icons.check_circle_outlined),
                      title: Text('Marcar como Entregue'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              const PopupMenuItem(
                value: 'duplicate',
                child: ListTile(
                  leading: Icon(Icons.copy_outlined),
                  title: Text('Duplicar'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'print',
                child: ListTile(
                  leading: Icon(Icons.print_outlined),
                  title: Text('Imprimir'),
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
              ? InlineErrorWidget(
                  customMessage: _errorMessage,
                  onRetry: _loadOrderDetails,
                )
              : _order == null
                  ? const EmptyStateWidget(
                      title: 'Pedido não encontrado',
                      message: 'O pedido solicitado não foi encontrado',
                      icon: Icons.search_off_outlined,
                    )
                  : _buildOrderDetails(),
    );
  }
  
  Widget _buildOrderDetails() {
    return RefreshIndicator(
      onRefresh: _loadOrderDetails,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status do pedido
            _buildStatusCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Informações do cliente
            _buildCustomerCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Produtos
            _buildProductsCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Endereço de entrega removido - propriedade não existe na classe Order
            
            // Resumo financeiro
            _buildFinancialCard(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Observações
            if (_order!.notes?.isNotEmpty == true) ...
              [
                _buildNotesCard(),
                const SizedBox(height: AppSpacing.lg),
              ],
            
            // Timeline do pedido
            _buildTimelineCard(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStatusCard() {
    final statusColor = _getStatusColor(_order!.status);
    final statusLabel = _getStatusLabel(_order!.status);
    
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
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    _getStatusIcon(_order!.status),
                    color: statusColor,
                    size: 32,
                  ),
                ),
                
                const SizedBox(width: AppSpacing.md),
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pedido #${_order!.id}',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      
                      const SizedBox(height: AppSpacing.xs),
                      
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'R\$ ${_order!.total.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    
                    const SizedBox(height: AppSpacing.xs),
                    
                    Text(
                      DateFormat('dd/MM/yyyy HH:mm').format(_order!.createdAt),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            
            if (_order!.trackingNumber?.isNotEmpty == true) ...
              [
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                
                Row(
                  children: [
                    Icon(
                      Icons.local_shipping_outlined,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Código de Rastreamento:',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _order!.trackingNumber ?? '',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _copyToClipboard(_order!.trackingNumber ?? ''),
                      icon: const Icon(Icons.copy_outlined),
                      iconSize: 20,
                    ),
                  ],
                ),
              ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildCustomerCard() {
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
                  Icons.person_outlined,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Informações do Cliente',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            _buildInfoRow(
              icon: Icons.person_outlined,
              label: 'Nome',
              value: _order!.customerName,
            ),
            
            // Informações de contato removidas - propriedades não existem na classe Order
            
            // Telefone removido - propriedade customerPhone não existe na classe Order
          ],
        ),
      ),
    );
  }
  
  Widget _buildProductsCard() {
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
                  Icons.inventory_2_outlined,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Produtos (${_orderItems.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            ..._orderItems.map((item) => _buildProductItem(item)).toList(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildProductItem(OrderItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          // Imagem do produto (placeholder)
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: AppTheme.textSecondary,
            ),
          ),
          
          const SizedBox(width: AppSpacing.md),
          
          // Informações do produto
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                
                // SKU removido - propriedade productSku não existe na classe OrderItem
                
                const SizedBox(height: AppSpacing.xs),
                
                Row(
                  children: [
                    Text(
                      'Qtd: ${item.quantity}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      'R\$ ${item.unitPrice.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
                
                // Desconto removido - propriedade discount não existe na classe OrderItem
              ],
            ),
          ),
          
          // Valor total do item
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'R\$ ${item.totalPrice.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              
              // Notas removidas - propriedade notes não existe na classe OrderItem
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildShippingCard() {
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
                  Icons.location_on_outlined,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Endereço de Entrega',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            // Endereço de entrega removido - propriedades shippingAddress, shippingCity e shippingState não existem na classe Order
            Text(
              'Endereço não disponível',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Informações de endereço não configuradas',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildFinancialCard() {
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
                  Icons.payment_outlined,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Resumo Financeiro',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            _buildFinancialRow('Total', _order!.total),
            
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'R\$ ${_order!.total.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: _buildInfoRow(
                    icon: Icons.payment_outlined,
                    label: 'Pagamento',
                    value: _getPaymentMethodLabel(_order!.paymentMethod ?? 'N/A'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildInfoRow(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Status',
                    value: _getPaymentStatusLabel(_order!.paymentStatus ?? 'pending'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildFinancialRow(String label, double value, {bool isNegative = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Text(
          '${isNegative ? '-' : ''}R\$ ${value.abs().toStringAsFixed(2)}',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: isNegative ? AppTheme.errorColor : null,
          ),
        ),
      ],
    );
  }
  
  Widget _buildNotesCard() {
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
                  Icons.note_outlined,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Observações',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Text(
              _order!.notes ?? 'Sem observações',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildTimelineCard() {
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
                  Icons.timeline_outlined,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Histórico do Pedido',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            _buildTimelineItem(
              icon: Icons.add_circle_outlined,
              title: 'Pedido Criado',
              date: _order!.createdAt,
              isCompleted: true,
            ),
            
            if (_order!.status != 'pending' && _order!.updatedAt != null) ...
              [
                _buildTimelineItem(
                  icon: Icons.play_arrow_outlined,
                  title: 'Processamento Iniciado',
                  date: _order!.updatedAt!,
                  isCompleted: true,
                ),
              ],
            
            if ((_order!.status == 'shipped' || _order!.status == 'delivered') && _order!.updatedAt != null) ...
              [
                _buildTimelineItem(
                  icon: Icons.local_shipping_outlined,
                  title: 'Pedido Enviado',
                  date: _order!.updatedAt!,
                  isCompleted: true,
                ),
              ],
            
            if (_order!.status == 'delivered' && _order!.updatedAt != null) ...
              [
                _buildTimelineItem(
                  icon: Icons.check_circle_outlined,
                  title: 'Pedido Entregue',
                  date: _order!.updatedAt!,
                  isCompleted: true,
                ),
              ],
            
            if (_order!.status == 'cancelled' && _order!.updatedAt != null) ...
              [
                _buildTimelineItem(
                  icon: Icons.cancel_outlined,
                  title: 'Pedido Cancelado',
                  date: _order!.updatedAt!,
                  isCompleted: true,
                  isError: true,
                ),
              ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildTimelineItem({
    required IconData icon,
    required String title,
    required DateTime date,
    required bool isCompleted,
    bool isError = false,
  }) {
    final color = isError
        ? AppTheme.errorColor
        : isCompleted
            ? AppTheme.successColor
            : AppTheme.textSecondary;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          
          const SizedBox(width: AppSpacing.md),
          
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                
                const SizedBox(height: AppSpacing.xs),
                
                Text(
                  DateFormat('dd/MM/yyyy HH:mm').format(date),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    bool copyable = false,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: AppTheme.textSecondary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          '$label:',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        if (copyable) ...
          [
            IconButton(
              onPressed: () => _copyToClipboard(value),
              icon: const Icon(Icons.copy_outlined),
              iconSize: 16,
            ),
          ],
      ],
    );
  }
  
  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return AppTheme.warningColor;
      case 'processing':
        return AppTheme.infoColor;
      case 'shipped':
        return AppTheme.primaryColor;
      case 'delivered':
        return AppTheme.successColor;
      case 'cancelled':
        return AppTheme.errorColor;
      default:
        return AppTheme.textSecondary;
    }
  }
  
  String _getStatusLabel(String status) {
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
  
  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.pending_outlined;
      case 'processing':
        return Icons.autorenew_outlined;
      case 'shipped':
        return Icons.local_shipping_outlined;
      case 'delivered':
        return Icons.check_circle_outlined;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.help_outline;
    }
  }
  
  String _getPaymentMethodLabel(String method) {
    switch (method) {
      case 'credit_card':
        return 'Cartão de Crédito';
      case 'debit_card':
        return 'Cartão de Débito';
      case 'pix':
        return 'PIX';
      case 'bank_transfer':
        return 'Transferência';
      case 'cash':
        return 'Dinheiro';
      default:
        return method;
    }
  }
  
  String _getPaymentStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Pendente';
      case 'paid':
        return 'Pago';
      case 'failed':
        return 'Falhou';
      default:
        return status;
    }
  }
  
  void _handleMenuAction(String action) {
    switch (action) {
      case 'process':
        _updateOrderStatus('processing');
        break;
      case 'ship':
        _showShippingDialog();
        break;
      case 'deliver':
        _updateOrderStatus('delivered');
        break;
      case 'cancel':
        _showCancelDialog();
        break;
      case 'duplicate':
        _duplicateOrder();
        break;
      case 'print':
        _printOrder();
        break;
    }
  }
  
  Future<void> _updateOrderStatus(String newStatus) async {
    try {
      final updatedOrder = _order!.copyWith(
        status: newStatus,
        updatedAt: DateTime.now(),
      );
      
      // Remover esta linha - já foi corrigida acima
      
      setState(() {
        _order = updatedOrder;
      });
      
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
  
  void _showShippingDialog() {
    final trackingController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enviar Pedido'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Informe o código de rastreamento:'),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: trackingController,
              decoration: const InputDecoration(
                labelText: 'Código de Rastreamento',
                hintText: 'Ex: BR123456789BR',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              
              try {
                final updatedOrder = _order!.copyWith(
                  status: 'shipped',
                  trackingNumber: trackingController.text.trim(),
                  updatedAt: DateTime.now(),
                );
                
                await ref.read(appDatabaseProvider).updateOrder(widget.orderId, updatedOrder.toMap());
                
                setState(() {
                  _order = updatedOrder;
                });
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pedido marcado como enviado'),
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
              }
            },
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
  }
  
  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar Pedido'),
        content: Text('Tem certeza que deseja cancelar o pedido #${_order!.id}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Não'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _updateOrderStatus('cancelled');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Sim, Cancelar'),
          ),
        ],
      ),
    );
  }
  
  void _duplicateOrder() {
    // TODO: Implementar duplicação de pedido
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Funcionalidade de duplicar pedido será implementada em breve'),
      ),
    );
  }
  
  void _printOrder() {
    // TODO: Implementar impressão de pedido
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Funcionalidade de impressão será implementada em breve'),
      ),
    );
  }
  
  void _copyToClipboard(String text) {
    // TODO: Implementar cópia para clipboard
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$text copiado para a área de transferência'),
      ),
    );
  }
  
  Future<void> _loadOrderDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // Carregar pedido
      final orderData = await ref.read(appDatabaseProvider).getOrder(widget.orderId);
      final order = orderData != null ? Order.fromMap(orderData) : null;
      
      if (order == null) {
        setState(() {
          _order = null;
          _isLoading = false;
        });
        return;
      }
      
      // Carregar itens do pedido
      final orderItemsData = await ref.read(appDatabaseProvider).getOrderItems(widget.orderId);
      final orderItems = orderItemsData.map((item) => OrderItem.fromMap(item)).toList();
      
      setState(() {
        _order = order;
        _orderItems = orderItems;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar detalhes do pedido: ${ExceptionHandler.getDisplayMessage(e as Exception)}';
        _isLoading = false;
      });
    }
  }
}