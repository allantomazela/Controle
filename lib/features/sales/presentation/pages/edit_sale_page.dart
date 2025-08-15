import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/models/product.dart';
import '../../../../core/models/order.dart';
import '../../../../core/models/order_item.dart';
import '../../../../shared/components/error_page.dart';

class EditSalePage extends ConsumerStatefulWidget {
  final String orderId;
  
  const EditSalePage({
    super.key,
    required this.orderId,
  });

  @override
  ConsumerState<EditSalePage> createState() => _EditSalePageState();
}

class _EditSalePageState extends ConsumerState<EditSalePage> {
  final _formKey = GlobalKey<FormState>();
  final _customerNameController = TextEditingController();
  final _customerEmailController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _shippingAddressController = TextEditingController();
  final _shippingCityController = TextEditingController();
  final _shippingStateController = TextEditingController();
  final _shippingZipController = TextEditingController();
  final _shippingCostController = TextEditingController();
  final _discountController = TextEditingController();
  final _notesController = TextEditingController();
  
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  Order? _originalOrder;
  List<OrderItem> _orderItems = [];
  List<Product> _availableProducts = [];
  
  String _paymentMethod = 'credit_card';
  String _paymentStatus = 'pending';
  
  @override
  void initState() {
    super.initState();
    _loadOrderData();
  }
  
  @override
  void dispose() {
    _customerNameController.dispose();
    _customerEmailController.dispose();
    _customerPhoneController.dispose();
    _shippingAddressController.dispose();
    _shippingCityController.dispose();
    _shippingStateController.dispose();
    _shippingZipController.dispose();
    _shippingCostController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text('Editar Pedido #${_originalOrder?.id ?? ''}'),
        actions: [
          if (!_isLoading && _originalOrder != null)
            TextButton(
              onPressed: _isSaving ? null : _saveOrder,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Salvar'),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? InlineErrorWidget(
                  customMessage: _errorMessage,
                  onRetry: _loadOrderData,
                )
              : _originalOrder == null
                  ? const EmptyStateWidget(
                      title: 'Pedido não encontrado',
                      message: 'O pedido solicitado não foi encontrado',
                      icon: Icons.search_off_outlined,
                    )
                  : _buildEditForm(),
    );
  }
  
  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Informações do cliente
            _buildCustomerSection(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Produtos
            _buildProductsSection(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Endereço de entrega
            _buildShippingSection(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Pagamento
            _buildPaymentSection(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Observações
            _buildNotesSection(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Resumo
            _buildSummarySection(),
            
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
  
  Widget _buildCustomerSection() {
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
            
            TextFormField(
              controller: _customerNameController,
              decoration: const InputDecoration(
                labelText: 'Nome do Cliente *',
                prefixIcon: Icon(Icons.person_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nome do cliente é obrigatório';
                }
                return null;
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _customerEmailController,
              decoration: const InputDecoration(
                labelText: 'E-mail',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value != null && value.isNotEmpty) {
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}\$').hasMatch(value)) {
                    return 'E-mail inválido';
                  }
                }
                return null;
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _customerPhoneController,
              decoration: const InputDecoration(
                labelText: 'Telefone',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildProductsSection() {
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
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: _showAddProductDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar'),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            if (_orderItems.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 48,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Nenhum produto adicionado',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Adicione produtos ao pedido',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._orderItems.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return _buildProductItem(item, index);
              }).toList(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildProductItem(OrderItem item, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppTheme.borderColor),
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
              ],
            ),
          ),
          
          // Ações
          Column(
            children: [
              Text(
                'R\$ ${item.totalPrice.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              
              const SizedBox(height: AppSpacing.sm),
              
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => _showEditProductDialog(index),
                    icon: const Icon(Icons.edit_outlined),
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: () => _removeProduct(index),
                    icon: const Icon(Icons.delete_outlined),
                    iconSize: 20,
                    color: AppTheme.errorColor,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildShippingSection() {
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
            
            TextFormField(
              controller: _shippingAddressController,
              decoration: const InputDecoration(
                labelText: 'Endereço',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              maxLines: 2,
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _shippingCityController,
                    decoration: const InputDecoration(
                      labelText: 'Cidade',
                      prefixIcon: Icon(Icons.location_city_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _shippingStateController,
                    decoration: const InputDecoration(
                      labelText: 'Estado',
                      prefixIcon: Icon(Icons.map_outlined),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _shippingZipController,
                    decoration: const InputDecoration(
                      labelText: 'CEP',
                      prefixIcon: Icon(Icons.pin_drop_outlined),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _shippingCostController,
                    decoration: const InputDecoration(
                      labelText: 'Custo do Frete',
                      prefixIcon: Icon(Icons.local_shipping_outlined),
                      prefixText: 'R\$ ',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        final cost = double.tryParse(value);
                        if (cost == null || cost < 0) {
                          return 'Valor inválido';
                        }
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildPaymentSection() {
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
                  'Pagamento',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _paymentMethod,
                    decoration: const InputDecoration(
                      labelText: 'Método de Pagamento',
                      prefixIcon: Icon(Icons.payment_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'credit_card',
                        child: Text('Cartão de Crédito'),
                      ),
                      DropdownMenuItem(
                        value: 'debit_card',
                        child: Text('Cartão de Débito'),
                      ),
                      DropdownMenuItem(
                        value: 'pix',
                        child: Text('PIX'),
                      ),
                      DropdownMenuItem(
                        value: 'bank_transfer',
                        child: Text('Transferência'),
                      ),
                      DropdownMenuItem(
                        value: 'cash',
                        child: Text('Dinheiro'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _paymentMethod = value;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _paymentStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status do Pagamento',
                      prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'pending',
                        child: Text('Pendente'),
                      ),
                      DropdownMenuItem(
                        value: 'paid',
                        child: Text('Pago'),
                      ),
                      DropdownMenuItem(
                        value: 'failed',
                        child: Text('Falhou'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _paymentStatus = value;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _discountController,
              decoration: const InputDecoration(
                labelText: 'Desconto',
                prefixIcon: Icon(Icons.discount_outlined),
                prefixText: 'R\$ ',
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value != null && value.isNotEmpty) {
                  final discount = double.tryParse(value);
                  if (discount == null || discount < 0) {
                    return 'Valor inválido';
                  }
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildNotesSection() {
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
            
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Observações adicionais',
                prefixIcon: Icon(Icons.note_outlined),
                hintText: 'Informações adicionais sobre o pedido...',
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSummarySection() {
    final subtotal = _calculateSubtotal();
    final shippingCost = double.tryParse(_shippingCostController.text) ?? 0.0;
    final discount = double.tryParse(_discountController.text) ?? 0.0;
    final total = subtotal + shippingCost - discount;
    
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
                  Icons.receipt_outlined,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Resumo do Pedido',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            _buildSummaryRow('Subtotal', subtotal),
            
            if (shippingCost > 0) ...
              [
                const SizedBox(height: AppSpacing.sm),
                _buildSummaryRow('Frete', shippingCost),
              ],
            
            if (discount > 0) ...
              [
                const SizedBox(height: AppSpacing.sm),
                _buildSummaryRow('Desconto', -discount, isNegative: true),
              ],
            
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
                  'R\$ ${total.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSummaryRow(String label, double value, {bool isNegative = false}) {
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
  
  double _calculateSubtotal() {
    return _orderItems.fold(0.0, (sum, item) => sum + item.totalPrice);
  }
  
  void _showAddProductDialog() {
    showDialog(
      context: context,
      builder: (context) => _AddProductDialog(
        availableProducts: _availableProducts,
        onProductAdded: _addProduct,
      ),
    );
  }
  
  void _showEditProductDialog(int index) {
    final item = _orderItems[index];
    showDialog(
      context: context,
      builder: (context) => _EditProductDialog(
        orderItem: item,
        onProductUpdated: (updatedItem) => _updateProduct(index, updatedItem),
      ),
    );
  }
  
  void _addProduct(OrderItem item) {
    setState(() {
      _orderItems.add(item);
    });
  }
  
  void _updateProduct(int index, OrderItem updatedItem) {
    setState(() {
      _orderItems[index] = updatedItem;
    });
  }
  
  void _removeProduct(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover Produto'),
        content: Text('Deseja remover "${_orderItems[index].productName}" do pedido?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                _orderItems.removeAt(index);
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _saveOrder() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    if (_orderItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Adicione pelo menos um produto ao pedido'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }
    
    setState(() {
      _isSaving = true;
    });
    
    try {
      final subtotal = _calculateSubtotal();
      final shippingCost = double.tryParse(_shippingCostController.text) ?? 0.0;
      final discount = double.tryParse(_discountController.text) ?? 0.0;
      final total = subtotal + shippingCost - discount;
      
      // Atualizar pedido
      final updatedOrder = _originalOrder!.copyWith(
        customerName: _customerNameController.text.trim(),
        updatedAt: DateTime.now(),
        total: total,
        paymentMethod: _paymentMethod,
        paymentStatus: _paymentStatus,
        notes: _notesController.text.trim(),
      );
      
      await ref.read(appDatabaseProvider).updateOrder(widget.orderId, updatedOrder.toMap());
      
      // Adicionar/atualizar itens do pedido
      for (final item in _orderItems) {
        await ref.read(appDatabaseProvider).insertOrderItem(OrderItem(
          id: item.id.isEmpty ? DateTime.now().millisecondsSinceEpoch.toString() : item.id,
          orderId: widget.orderId,
          productId: item.productId,
          productName: item.productName,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          totalPrice: item.totalPrice,
        ));
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pedido atualizado com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar pedido: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }
  
  Future<void> _loadOrderData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // Carregar pedido
      final orderMap = await ref.read(appDatabaseProvider).getOrder(widget.orderId);
      
      if (orderMap == null) {
        setState(() {
          _originalOrder = null;
          _isLoading = false;
        });
        return;
      }
      
      final order = Order.fromMap(orderMap);
      
      // Carregar itens do pedido
      final orderItemsMap = await ref.read(appDatabaseProvider).getOrderItems(widget.orderId);
      final orderItems = orderItemsMap.map((item) => OrderItem.fromMap(item)).toList();
      
      // Carregar produtos disponíveis
      final products = await ref.read(appDatabaseProvider).getAllProducts();
      
      // Preencher formulário
      _customerNameController.text = order.customerName;
      // Campos removidos - não existem na classe Order:
      // customerEmail, customerPhone, shippingAddress, shippingCity, shippingState, shippingZip, shippingCost, discount
      _notesController.text = order.notes ?? '';
      
      setState(() {
        _originalOrder = order;
        _orderItems = orderItems;
        _availableProducts = products;
        _paymentMethod = order.paymentMethod ?? '';
        _paymentStatus = order.paymentStatus ?? '';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar dados do pedido: ${ExceptionHandler.getDisplayMessage(e as Exception)}';
        _isLoading = false;
      });
    }
  }
}

// Dialog para adicionar produto
class _AddProductDialog extends StatefulWidget {
  final List<Product> availableProducts;
  final Function(OrderItem) onProductAdded;
  
  const _AddProductDialog({
    required this.availableProducts,
    required this.onProductAdded,
  });
  
  @override
  State<_AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<_AddProductDialog> {
  final _quantityController = TextEditingController(text: '1');
  final _discountController = TextEditingController();
  final _notesController = TextEditingController();
  
  Product? _selectedProduct;
  
  @override
  void dispose() {
    _quantityController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Adicionar Produto'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<Product>(
              value: _selectedProduct,
              decoration: const InputDecoration(
                labelText: 'Produto',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              items: widget.availableProducts.map((product) {
                return DropdownMenuItem(
                  value: product,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name),
                      Text(
                        'R\$ ${product.price.toStringAsFixed(2)} - Estoque: ${product.stock}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (product) {
                setState(() {
                  _selectedProduct = product;
                });
              },
              validator: (value) {
                if (value == null) {
                  return 'Selecione um produto';
                }
                return null;
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _quantityController,
              decoration: const InputDecoration(
                labelText: 'Quantidade',
                prefixIcon: Icon(Icons.numbers),
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Quantidade é obrigatória';
                }
                final quantity = int.tryParse(value);
                if (quantity == null || quantity <= 0) {
                  return 'Quantidade inválida';
                }
                if (_selectedProduct != null && quantity > _selectedProduct!.stock) {
                  return 'Quantidade maior que o estoque disponível';
                }
                return null;
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _discountController,
              decoration: const InputDecoration(
                labelText: 'Desconto',
                prefixIcon: Icon(Icons.discount_outlined),
                prefixText: 'R\$ ',
              ),
              keyboardType: TextInputType.number,
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Observações',
                prefixIcon: Icon(Icons.note_outlined),
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _addProduct,
          child: const Text('Adicionar'),
        ),
      ],
    );
  }
  
  void _addProduct() {
    if (_selectedProduct == null) {
      return;
    }
    
    final quantity = int.tryParse(_quantityController.text) ?? 0;
    if (quantity <= 0) {
      return;
    }
    
    final discount = double.tryParse(_discountController.text) ?? 0.0;
    final unitPrice = _selectedProduct!.price;
    final totalPrice = unitPrice * quantity;
    final finalPrice = totalPrice - discount;
    
    final orderItem = OrderItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      orderId: '',
      productId: _selectedProduct!.id,
      productName: _selectedProduct!.name,
      quantity: quantity,
      unitPrice: unitPrice,
      totalPrice: totalPrice,
    );
    
    widget.onProductAdded(orderItem);
    Navigator.of(context).pop();
  }
}

// Dialog para editar produto
class _EditProductDialog extends StatefulWidget {
  final OrderItem orderItem;
  final Function(OrderItem) onProductUpdated;
  
  const _EditProductDialog({
    required this.orderItem,
    required this.onProductUpdated,
  });
  
  @override
  State<_EditProductDialog> createState() => _EditProductDialogState();
}

class _EditProductDialogState extends State<_EditProductDialog> {
  late final TextEditingController _quantityController;
  late final TextEditingController _discountController;
  late final TextEditingController _notesController;
  
  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(text: widget.orderItem.quantity.toString());
    _discountController = TextEditingController(text: '0');
    _notesController = TextEditingController(text: '');
  }
  
  @override
  void dispose() {
    _quantityController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Editar ${widget.orderItem.productName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _quantityController,
            decoration: const InputDecoration(
              labelText: 'Quantidade',
              prefixIcon: Icon(Icons.numbers),
            ),
            keyboardType: TextInputType.number,
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          TextFormField(
            controller: _discountController,
            decoration: const InputDecoration(
              labelText: 'Desconto',
              prefixIcon: Icon(Icons.discount_outlined),
              prefixText: 'R\$ ',
            ),
            keyboardType: TextInputType.number,
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          TextFormField(
            controller: _notesController,
            decoration: const InputDecoration(
              labelText: 'Observações',
              prefixIcon: Icon(Icons.note_outlined),
            ),
            maxLines: 2,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _updateProduct,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
  
  void _updateProduct() {
    final quantity = int.tryParse(_quantityController.text) ?? 0;
    if (quantity <= 0) {
      return;
    }
    
    final discount = double.tryParse(_discountController.text) ?? 0.0;
    final unitPrice = widget.orderItem.unitPrice;
    final totalPrice = unitPrice * quantity;
    final finalPrice = totalPrice - discount;
    
    final updatedItem = widget.orderItem.copyWith(
      quantity: quantity,
      totalPrice: totalPrice,
    );
    
    widget.onProductUpdated(updatedItem);
    Navigator.of(context).pop();
  }
}