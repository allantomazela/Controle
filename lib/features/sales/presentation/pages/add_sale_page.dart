import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../../../shared/components/error_page.dart';

class AddSalePage extends ConsumerStatefulWidget {
  const AddSalePage({super.key});

  @override
  ConsumerState<AddSalePage> createState() => _AddSalePageState();
}

class _AddSalePageState extends ConsumerState<AddSalePage> {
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
  
  bool _isLoading = false;
  bool _isLoadingProducts = true;
  String? _errorMessage;
  List<Product> _products = [];
  List<OrderItem> _orderItems = [];
  String _paymentMethod = 'credit_card';
  String _paymentStatus = 'pending';
  
  double get _subtotal {
    return _orderItems.fold(0.0, (sum, item) => sum + item.totalPrice);
  }
  
  double get _shippingCost {
    return double.tryParse(_shippingCostController.text) ?? 0.0;
  }
  
  double get _discount {
    return double.tryParse(_discountController.text) ?? 0.0;
  }
  
  double get _total {
    return _subtotal + _shippingCost - _discount;
  }

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _shippingCostController.text = '0.00';
    _discountController.text = '0.00';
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
        title: const Text('Novo Pedido'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveDraft,
            child: const Text('Salvar Rascunho'),
          ),
        ],
      ),
      body: _isLoadingProducts
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? InlineErrorWidget(
                  customMessage: _errorMessage,
                  onRetry: _loadProducts,
                )
              : _buildForm(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }
  
  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Informações do Cliente
            _buildSectionCard(
              title: 'Informações do Cliente',
              icon: Icons.person_outlined,
              children: [
                TextFormField(
                  controller: _customerNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nome do Cliente *',
                    hintText: 'Digite o nome completo',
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
                    hintText: 'cliente@email.com',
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
                    hintText: '(11) 99999-9999',
                  ),
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(11),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Produtos
            _buildSectionCard(
              title: 'Produtos',
              icon: Icons.inventory_2_outlined,
              children: [
                ..._orderItems.map((item) => _buildOrderItemCard(item)).toList(),
                
                const SizedBox(height: AppSpacing.md),
                
                OutlinedButton.icon(
                  onPressed: _showAddProductDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar Produto'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Endereço de Entrega
            _buildSectionCard(
              title: 'Endereço de Entrega',
              icon: Icons.location_on_outlined,
              children: [
                TextFormField(
                  controller: _shippingAddressController,
                  decoration: const InputDecoration(
                    labelText: 'Endereço',
                    hintText: 'Rua, número, complemento',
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
                        ),
                      ),
                    ),
                    
                    const SizedBox(width: AppSpacing.md),
                    
                    Expanded(
                      child: TextFormField(
                        controller: _shippingStateController,
                        decoration: const InputDecoration(
                          labelText: 'Estado',
                        ),
                        maxLength: 2,
                        textCapitalization: TextCapitalization.characters,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: AppSpacing.md),
                
                TextFormField(
                  controller: _shippingZipController,
                  decoration: const InputDecoration(
                    labelText: 'CEP',
                    hintText: '00000-000',
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Pagamento e Valores
            _buildSectionCard(
              title: 'Pagamento e Valores',
              icon: Icons.payment_outlined,
              children: [
                DropdownButtonFormField<String>(
                  value: _paymentMethod,
                  decoration: const InputDecoration(
                    labelText: 'Método de Pagamento',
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
                      child: Text('Transferência Bancária'),
                    ),
                    DropdownMenuItem(
                      value: 'cash',
                      child: Text('Dinheiro'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _paymentMethod = value!;
                    });
                  },
                ),
                
                const SizedBox(height: AppSpacing.md),
                
                DropdownButtonFormField<String>(
                  value: _paymentStatus,
                  decoration: const InputDecoration(
                    labelText: 'Status do Pagamento',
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
                    setState(() {
                      _paymentStatus = value!;
                    });
                  },
                ),
                
                const SizedBox(height: AppSpacing.md),
                
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _shippingCostController,
                        decoration: const InputDecoration(
                          labelText: 'Frete',
                          prefixText: 'R\$ ',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                        ],
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    
                    const SizedBox(width: AppSpacing.md),
                    
                    Expanded(
                      child: TextFormField(
                        controller: _discountController,
                        decoration: const InputDecoration(
                          labelText: 'Desconto',
                          prefixText: 'R\$ ',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                        ],
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Observações
            _buildSectionCard(
              title: 'Observações',
              icon: Icons.note_outlined,
              children: [
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Observações do Pedido',
                    hintText: 'Informações adicionais sobre o pedido...',
                  ),
                  maxLines: 3,
                ),
              ],
            ),
            
            const SizedBox(height: 100), // Espaço para o bottom bar
          ],
        ),
      ),
    );
  }
  
  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryColor),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
  
  Widget _buildOrderItemCard(OrderItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            // Imagem do produto (placeholder)
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: Colors.grey[300]!),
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
                  
                  const SizedBox(height: AppSpacing.xs),
                  
                  Text(
                    'Total: R\$ ${item.totalPrice.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            
            // Botões de ação
            Column(
              children: [
                IconButton(
                  onPressed: () => _editOrderItem(item),
                  icon: const Icon(Icons.edit_outlined),
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: () => _removeOrderItem(item),
                  icon: const Icon(Icons.delete_outlined),
                  iconSize: 20,
                  color: AppTheme.errorColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Resumo dos valores
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Subtotal:'),
              Text('R\$ ${_subtotal.toStringAsFixed(2)}'),
            ],
          ),
          
          if (_shippingCost > 0) ...
            [
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Frete:'),
                  Text('R\$ ${_shippingCost.toStringAsFixed(2)}'),
                ],
              ),
            ],
          
          if (_discount > 0) ...
            [
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Desconto:'),
                  Text('- R\$ ${_discount.toStringAsFixed(2)}'),
                ],
              ),
            ],
          
          const Divider(),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total:',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'R\$ ${_total.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          // Botão de salvar
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading || _orderItems.isEmpty ? null : _saveOrder,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Criar Pedido'),
            ),
          ),
        ],
      ),
    );
  }
  
  void _showAddProductDialog() {
    showDialog(
      context: context,
      builder: (context) => _AddProductDialog(
        products: _products,
        onProductSelected: _addOrderItem,
      ),
    );
  }
  
  void _addOrderItem(Product product, int quantity, double? customPrice) {
    final unitPrice = customPrice ?? product.price;
    final totalPrice = unitPrice * quantity;
    
    final orderItem = OrderItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      orderId: '',
      productId: product.id,
      productName: product.name,
      quantity: quantity,
      unitPrice: unitPrice,
      totalPrice: totalPrice,
    );
    
    setState(() {
      _orderItems.add(orderItem);
    });
  }
  
  void _editOrderItem(OrderItem item) {
    final product = _products.firstWhere(
      (p) => p.id == item.productId,
      orElse: () => Product(
        id: item.productId,
        name: item.productName,
        description: '',
        sku: '',
        barcode: '',
        category: '',
        price: item.unitPrice,
        cost: 0.0,
        stock: 0,
        minStock: 0,
        maxStock: 0,
        unit: '',
        location: '',
        supplier: '',
        imageUrl: '',
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: '',
        lastSyncAt: null,
        needsSync: false,
      ),
    );
    
    showDialog(
      context: context,
      builder: (context) => _EditProductDialog(
        product: product,
        initialQuantity: item.quantity,
        initialPrice: item.unitPrice,
        onProductUpdated: (quantity, customPrice) {
          final unitPrice = customPrice ?? product.price;
          final totalPrice = unitPrice * quantity;
          
          setState(() {
            final index = _orderItems.indexOf(item);
            _orderItems[index] = OrderItem(
              id: item.id,
              orderId: item.orderId,
              productId: item.productId,
              productName: item.productName,
              quantity: quantity,
              unitPrice: unitPrice,
              totalPrice: totalPrice,
            );
          });
        },
      ),
    );
  }
  
  void _removeOrderItem(OrderItem item) {
    setState(() {
      _orderItems.remove(item);
    });
  }
  
  Future<void> _loadProducts() async {
    setState(() {
      _isLoadingProducts = true;
      _errorMessage = null;
    });
    
    try {
      final products = await ref.read(appDatabaseProvider).getAllProducts();
      
      setState(() {
        _products = products.where((p) => p.isActive).toList();
        _isLoadingProducts = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar produtos: ${e.toString()}';
        _isLoadingProducts = false;
      });
    }
  }
  
  Future<void> _saveDraft() async {
    // TODO: Implementar salvamento de rascunho
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Funcionalidade de rascunho será implementada em breve'),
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
      _isLoading = true;
    });
    
    try {
      final now = DateTime.now();
      
      // Gerar número do pedido
      final orderNumber = 'PED${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
      
      // Criar pedido
      final order = Order(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        customerId: '',
        customerName: _customerNameController.text.trim(),
        createdAt: now,
        updatedAt: now,
        status: 'pending',
        paymentStatus: _paymentStatus,
        paymentMethod: _paymentMethod,
        total: _total,
        notes: _notesController.text.trim(),
        trackingNumber: '',
      );
      
      // Salvar pedido
      await ref.read(appDatabaseProvider).insertOrder(order);
      
      // Atualizar itens do pedido com o ID do pedido
      final updatedItems = _orderItems.map((item) => OrderItem(
        id: item.id,
        orderId: order.id,
        productId: item.productId,
        productName: item.productName,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        totalPrice: item.totalPrice,
      )).toList();
      
      // Salvar itens do pedido
      for (final item in updatedItems) {
        await ref.read(appDatabaseProvider).insertOrderItem(item);
      }
      
      // Atualizar estoque dos produtos
      for (final item in updatedItems) {
        final product = _products.firstWhere((p) => p.id == item.productId);
        final newStock = product.stock - item.quantity;
        
        await ref.read(appDatabaseProvider).updateProduct(product.id, {
          'stock': newStock,
          'updated_at': now.toIso8601String(),
        });
        
        // Criar movimento de estoque
        await ref.read(appDatabaseProvider).createStockMovement({
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'product_id': product.id,
          'product_name': product.name,
          'product_sku': product.sku,
          'type': 'out',
          'quantity': item.quantity,
          'previous_stock': product.stock,
          'new_stock': newStock,
          'unit_cost': product.cost,
          'total_cost': product.cost * item.quantity,
          'reason': 'sale',
          'notes': 'Venda - Pedido #${order.id}',
          'order_id': order.id,
          'supplier_id': '',
          'supplier_name': '',
          'document_reference': order.id,
          'location': product.location,
          'performed_by': '',
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
          'user_id': '',
          'last_sync_at': null,
          'needs_sync': 1,
        });
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pedido criado com sucesso!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao criar pedido: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}

// Dialog para adicionar produto
class _AddProductDialog extends StatefulWidget {
  final List<Product> products;
  final Function(Product, int, double?) onProductSelected;
  
  const _AddProductDialog({
    required this.products,
    required this.onProductSelected,
  });
  
  @override
  State<_AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<_AddProductDialog> {
  final _searchController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _priceController = TextEditingController();
  
  List<Product> _filteredProducts = [];
  Product? _selectedProduct;
  bool _useCustomPrice = false;
  
  @override
  void initState() {
    super.initState();
    _filteredProducts = widget.products;
    _searchController.addListener(_filterProducts);
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            // Header
            Row(
              children: [
                const Text(
                  'Adicionar Produto',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            
            const Divider(),
            
            // Busca de produtos
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Buscar produtos...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            // Lista de produtos
            Expanded(
              child: ListView.builder(
                itemCount: _filteredProducts.length,
                itemBuilder: (context, index) {
                  final product = _filteredProducts[index];
                  final isSelected = _selectedProduct?.id == product.id;
                  
                  return Card(
                    color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : null,
                    child: ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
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
                      title: Text(product.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (product.sku.isNotEmpty)
                            Text('SKU: ${product.sku}'),
                          Text('Estoque: ${product.stock} ${product.unit}'),
                          Text('R\$ ${product.price.toStringAsFixed(2)}'),
                        ],
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle, color: AppTheme.primaryColor)
                          : null,
                      onTap: () {
                        setState(() {
                          _selectedProduct = product;
                          _priceController.text = product.price.toStringAsFixed(2);
                        });
                      },
                    ),
                  );
                },
              ),
            ),
            
            if (_selectedProduct != null) ...
              [
                const Divider(),
                
                // Configurações do produto
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        decoration: const InputDecoration(
                          labelText: 'Quantidade',
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                    ),
                    
                    const SizedBox(width: AppSpacing.md),
                    
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        decoration: const InputDecoration(
                          labelText: 'Preço Unitário',
                          prefixText: 'R\$ ',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                        ],
                        enabled: _useCustomPrice,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: AppSpacing.sm),
                
                CheckboxListTile(
                  title: const Text('Usar preço personalizado'),
                  value: _useCustomPrice,
                  onChanged: (value) {
                    setState(() {
                      _useCustomPrice = value ?? false;
                      if (!_useCustomPrice) {
                        _priceController.text = _selectedProduct!.price.toStringAsFixed(2);
                      }
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                
                const SizedBox(height: AppSpacing.md),
                
                // Botões
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    
                    const SizedBox(width: AppSpacing.md),
                    
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _addProduct,
                        child: const Text('Adicionar'),
                      ),
                    ),
                  ],
                ),
              ],
          ],
        ),
      ),
    );
  }
  
  void _filterProducts() {
    final query = _searchController.text.toLowerCase();
    
    setState(() {
      _filteredProducts = widget.products.where((product) {
        return product.name.toLowerCase().contains(query) ||
               product.sku.toLowerCase().contains(query) ||
               product.category.toLowerCase().contains(query);
      }).toList();
    });
  }
  
  void _addProduct() {
    if (_selectedProduct == null) return;
    
    final quantity = int.tryParse(_quantityController.text) ?? 1;
    final customPrice = _useCustomPrice
        ? double.tryParse(_priceController.text)
        : null;
    
    if (quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quantidade deve ser maior que zero'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }
    
    if (quantity > _selectedProduct!.stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Quantidade não pode ser maior que o estoque disponível (${_selectedProduct!.stock})'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }
    
    widget.onProductSelected(_selectedProduct!, quantity, customPrice);
    Navigator.of(context).pop();
  }
}

// Dialog para editar produto no pedido
class _EditProductDialog extends StatefulWidget {
  final Product product;
  final int initialQuantity;
  final double initialPrice;
  final Function(int, double?) onProductUpdated;
  
  const _EditProductDialog({
    required this.product,
    required this.initialQuantity,
    required this.initialPrice,
    required this.onProductUpdated,
  });
  
  @override
  State<_EditProductDialog> createState() => _EditProductDialogState();
}

class _EditProductDialogState extends State<_EditProductDialog> {
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  
  bool _useCustomPrice = false;
  
  @override
  void initState() {
    super.initState();
    _quantityController = TextEditingController(text: widget.initialQuantity.toString());
    _priceController = TextEditingController(text: widget.initialPrice.toStringAsFixed(2));
    _useCustomPrice = widget.initialPrice != widget.product.price;
  }
  
  @override
  void dispose() {
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar Produto'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.product.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          TextFormField(
            controller: _quantityController,
            decoration: const InputDecoration(
              labelText: 'Quantidade',
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          TextFormField(
            controller: _priceController,
            decoration: const InputDecoration(
              labelText: 'Preço Unitário',
              prefixText: 'R\$ ',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
            ],
            enabled: _useCustomPrice,
          ),
          
          const SizedBox(height: AppSpacing.sm),
          
          CheckboxListTile(
            title: const Text('Usar preço personalizado'),
            value: _useCustomPrice,
            onChanged: (value) {
              setState(() {
                _useCustomPrice = value ?? false;
                if (!_useCustomPrice) {
                  _priceController.text = widget.product.price.toStringAsFixed(2);
                }
              });
            },
            controlAffinity: ListTileControlAffinity.leading,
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
    final quantity = int.tryParse(_quantityController.text) ?? 1;
    final customPrice = _useCustomPrice
        ? double.tryParse(_priceController.text)
        : null;
    
    if (quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quantidade deve ser maior que zero'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }
    
    widget.onProductUpdated(quantity, customPrice);
    Navigator.of(context).pop();
  }
}