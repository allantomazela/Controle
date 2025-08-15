import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/models/product.dart';
import '../../../../core/models/order.dart';
import '../../../../core/models/order_item.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../shared/components/error_page.dart';

class SalesPage extends ConsumerStatefulWidget {
  const SalesPage({super.key});

  @override
  ConsumerState<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends ConsumerState<SalesPage> {
  final _searchController = TextEditingController();
  
  bool _isLoading = true;
  List<Order> _orders = [];
  List<Order> _filteredOrders = [];
  String? _errorMessage;
  String _selectedFilter = 'all'; // all, pending, processing, shipped, delivered, cancelled
  String _selectedSort = 'created'; // created, total, status, customer
  bool _sortAscending = false; // Mais recentes primeiro por padrão
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    _loadOrders();
    _searchController.addListener(_filterOrders);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        children: [
          // Header com busca e filtros
          _buildHeader(),
          
          // Lista de pedidos
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? InlineErrorWidget(
                        customMessage: _errorMessage,
                        onRetry: _loadOrders,
                      )
                    : _buildOrdersList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('${AppRoutes.sales}/add'),
        child: const Icon(Icons.add),
      ),
    );
  }
  
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Barra de busca
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Buscar pedidos...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _filterOrders();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: AppTheme.backgroundColor,
            ),
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          // Filtros e ordenação
          Row(
            children: [
              // Filtro por status
              Expanded(
                child: _buildFilterChips(),
              ),
              const SizedBox(width: AppSpacing.sm),
              
              // Filtro por data
              _buildDateFilterButton(),
              const SizedBox(width: AppSpacing.sm),
              
              // Ordenação
              _buildSortButton(),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildChip(
            label: 'Todos',
            value: 'all',
            count: _orders.length,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildChip(
            label: 'Pendentes',
            value: 'pending',
            count: _orders.where((o) => o.status == 'pending').length,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildChip(
            label: 'Processando',
            value: 'processing',
            count: _orders.where((o) => o.status == 'processing').length,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildChip(
            label: 'Enviados',
            value: 'shipped',
            count: _orders.where((o) => o.status == 'shipped').length,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildChip(
            label: 'Entregues',
            value: 'delivered',
            count: _orders.where((o) => o.status == 'delivered').length,
          ),
        ],
      ),
    );
  }
  
  Widget _buildChip({
    required String label,
    required String value,
    required int count,
  }) {
    final isSelected = _selectedFilter == value;
    
    return FilterChip(
      label: Text('$label ($count)'),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
        _filterOrders();
      },
      backgroundColor: AppTheme.backgroundColor,
      selectedColor: AppTheme.primaryColor.withOpacity(0.2),
      checkmarkColor: AppTheme.primaryColor,
    );
  }
  
  Widget _buildDateFilterButton() {
    return IconButton(
      icon: Icon(
        Icons.date_range,
        color: _dateRange != null ? AppTheme.primaryColor : null,
      ),
      onPressed: _showDateRangePicker,
      tooltip: 'Filtrar por período',
    );
  }
  
  Widget _buildSortButton() {
    return PopupMenuButton<String>(
      icon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.sort),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
            size: 16,
          ),
        ],
      ),
      onSelected: (value) {
        setState(() {
          if (_selectedSort == value) {
            _sortAscending = !_sortAscending;
          } else {
            _selectedSort = value;
            _sortAscending = value == 'created' ? false : true;
          }
        });
        _filterOrders();
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'created',
          child: Text('Data de Criação'),
        ),
        const PopupMenuItem(
          value: 'total',
          child: Text('Valor Total'),
        ),
        const PopupMenuItem(
          value: 'status',
          child: Text('Status'),
        ),
        const PopupMenuItem(
          value: 'customer',
          child: Text('Cliente'),
        ),
      ],
    );
  }
  
  Widget _buildOrdersList() {
    if (_filteredOrders.isEmpty) {
      return EmptyStateWidget(
        title: 'Nenhum pedido encontrado',
        message: _searchController.text.isNotEmpty || _dateRange != null
            ? 'Tente ajustar os filtros de busca'
            : 'Crie seu primeiro pedido para começar',
        icon: Icons.shopping_cart_outlined,
        actionLabel: 'Novo Pedido',
        onAction: () => context.push('${AppRoutes.sales}/add'),
      );
    }
    
    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _filteredOrders.length,
        itemBuilder: (context, index) {
          final order = _filteredOrders[index];
          return _buildOrderCard(order);
        },
      ),
    );
  }
  
  Widget _buildOrderCard(Order order) {
    final statusColor = _getStatusColor(order.status);
    final statusLabel = _getStatusLabel(order.status);
    
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      elevation: AppElevation.sm,
      child: InkWell(
        onTap: () => context.push('${AppRoutes.sales}/${order.id}'),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header do pedido
              Row(
                children: [
                  // Ícone do status
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(
                      _getStatusIcon(order.status),
                      color: statusColor,
                      size: 24,
                    ),
                  ),
                  
                  const SizedBox(width: AppSpacing.md),
                  
                  // Informações do pedido
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Pedido #${order.id}',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: AppSpacing.xs),
                        
                        Text(
                          order.customerName,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        
                        const SizedBox(height: AppSpacing.xs),
                        
                        Row(
                          children: [
                            Text(
                              'R\$ ${order.total.toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Text(
                              DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Menu de ações
                  PopupMenuButton<String>(
                    onSelected: (value) => _handleOrderAction(value, order),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'view',
                        child: ListTile(
                          leading: Icon(Icons.visibility_outlined),
                          title: Text('Ver Detalhes'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      if (order.status == 'pending') ...
                        [
                          const PopupMenuItem(
                            value: 'edit',
                            child: ListTile(
                              leading: Icon(Icons.edit_outlined),
                              title: Text('Editar'),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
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
                      if (order.status == 'processing') ...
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
                      if (order.status == 'shipped') ...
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
                    ],
                  ),
                ],
              ),
              
              // Informações adicionais
              if (order.paymentMethod?.isNotEmpty == true) ...
                [
                  const SizedBox(height: AppSpacing.sm),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  
                  Row(
                    children: [
                      Icon(
                        Icons.payment_outlined,
                        size: 16,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        _getPaymentMethodLabel(order.paymentMethod!),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
            ],
          ),
        ),
      ),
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
  
  void _handleOrderAction(String action, Order order) {
    switch (action) {
      case 'view':
        context.push('${AppRoutes.sales}/${order.id}');
        break;
      case 'edit':
        context.push('${AppRoutes.sales}/${order.id}/edit');
        break;
      case 'process':
        _updateOrderStatus(order, 'processing');
        break;
      case 'ship':
        _updateOrderStatus(order, 'shipped');
        break;
      case 'deliver':
        _updateOrderStatus(order, 'delivered');
        break;
      case 'cancel':
        _showCancelOrderDialog(order);
        break;
      case 'duplicate':
        _duplicateOrder(order);
        break;
    }
  }
  
  Future<void> _updateOrderStatus(Order order, String newStatus) async {
    try {
      await ref.read(appDatabaseProvider).updateOrder(
        order.id,
        order.copyWith(
          status: newStatus,
          updatedAt: DateTime.now(),
        ).toMap(),
      );
      
      _loadOrders();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status do pedido atualizado para ${_getStatusLabel(newStatus)}'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao atualizar status: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  void _showCancelOrderDialog(Order order) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar Pedido'),
        content: Text('Tem certeza que deseja cancelar o pedido #${order.id}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Não'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _updateOrderStatus(order, 'cancelled');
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
  
  void _duplicateOrder(Order order) {
    // TODO: Implementar duplicação de pedido
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Funcionalidade de duplicar pedido será implementada em breve'),
      ),
    );
  }
  
  Future<void> _showDateRangePicker() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _dateRange,
    );
    
    if (picked != null) {
      setState(() {
        _dateRange = picked;
      });
      _filterOrders();
    }
  }
  
  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      final ordersData = await ref.read(appDatabaseProvider).getOrders();
      final orders = ordersData.map((orderMap) => Order.fromMap(orderMap)).toList();
      
      setState(() {
        _orders = orders;
        _isLoading = false;
      });
      
      _filterOrders();
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar pedidos: ${e.toString()}';
        _isLoading = false;
      });
    }
  }
  
  void _filterOrders() {
    List<Order> filtered = List.from(_orders);
    
    // Filtrar por status
    if (_selectedFilter != 'all') {
      filtered = filtered.where((o) => o.status == _selectedFilter).toList();
    }
    
    // Filtrar por data
    if (_dateRange != null) {
      filtered = filtered.where((o) {
        return o.createdAt.isAfter(_dateRange!.start.subtract(const Duration(days: 1))) &&
               o.createdAt.isBefore(_dateRange!.end.add(const Duration(days: 1)));
      }).toList();
    }
    
    // Filtrar por busca
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((o) {
        return o.id.toLowerCase().contains(query) ||
               o.customerName.toLowerCase().contains(query);
      }).toList();
    }
    
    // Ordenar
    filtered.sort((a, b) {
      int comparison;
      
      switch (_selectedSort) {
        case 'created':
          comparison = a.createdAt.compareTo(b.createdAt);
          break;
        case 'total':
          comparison = a.total.compareTo(b.total);
          break;
        case 'status':
          comparison = a.status.compareTo(b.status);
          break;
        case 'customer':
          comparison = (a.customerName ?? '').compareTo(b.customerName ?? '');
          break;
        default:
          comparison = 0;
      }
      
      return _sortAscending ? comparison : -comparison;
    });
    
    setState(() {
      _filteredOrders = filtered;
    });
  }
}