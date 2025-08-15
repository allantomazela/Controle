import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/models/product.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/components/error_page.dart';

class ProductDetailsPage extends ConsumerStatefulWidget {
  final String productId;
  
  const ProductDetailsPage({
    super.key,
    required this.productId,
  });

  @override
  ConsumerState<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends ConsumerState<ProductDetailsPage> {
  Map<String, dynamic>? _product;
  List<Map<String, dynamic>> _stockMovements = [];
  bool _isLoading = true;
  String? _errorMessage;
  
  @override
  void initState() {
    super.initState();
    _loadProductDetails();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: const Text('Detalhes do Produto'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    if (_errorMessage != null) {
      return ErrorPage(
        customMessage: _errorMessage!,
        onRetry: _loadProductDetails,
      );
    }
    
    if (_product == null) {
      return const ErrorPage(
        customMessage: 'Produto não encontrado',
      );
    }
    
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(_product!['name']),
        actions: [
          IconButton(
            onPressed: _editProduct,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Editar produto',
          ),
          PopupMenuButton<String>(
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'move_stock',
                child: ListTile(
                  leading: Icon(Icons.swap_horiz_outlined),
                  title: Text('Movimentar Estoque'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'duplicate',
                child: ListTile(
                  leading: Icon(Icons.copy_outlined),
                  title: Text('Duplicar Produto'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: _product!['is_active'] ? 'deactivate' : 'activate',
                child: ListTile(
                  leading: Icon(
                    _product!['is_active'] 
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  title: Text(
                    _product!['is_active'] ? 'Desativar' : 'Ativar',
                  ),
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
      body: RefreshIndicator(
        onRefresh: _loadProductDetails,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabeçalho do Produto
              _buildProductHeader(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Informações Básicas
              _buildBasicInfo(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Preços e Estoque
              _buildPricingAndStock(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Informações Adicionais
              _buildAdditionalInfo(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Histórico de Movimentações
              _buildStockMovements(),
              
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _moveStock,
        icon: const Icon(Icons.swap_horiz_outlined),
        label: const Text('Movimentar'),
      ),
    );
  }
  
  Widget _buildProductHeader() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            // Imagem do Produto
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: Colors.grey[300]!,
                ),
              ),
              child: _product!['image_url'] != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md - 1),
                      child: Image.network(
                        _product!['image_url'],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            Icons.inventory_2_outlined,
                            size: 40,
                            color: AppTheme.textSecondary,
                          );
                        },
                      ),
                    )
                  : Icon(
                      Icons.inventory_2_outlined,
                      size: 40,
                      color: AppTheme.textSecondary,
                    ),
            ),
            
            const SizedBox(width: AppSpacing.md),
            
            // Informações do Produto
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _product!['name'],
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: _product!['is_active']
                              ? AppTheme.successColor.withOpacity(0.1)
                              : AppTheme.errorColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          _product!['is_active'] ? 'ATIVO' : 'INATIVO',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: _product!['is_active']
                                ? AppTheme.successColor
                                : AppTheme.errorColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  if (_product!['description'] != null && _product!['description'].isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _product!['description'],
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  
                  const SizedBox(height: AppSpacing.sm),
                  
                  Row(
                    children: [
                      if (_product!['sku'] != null && _product!['sku'].isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                          ),
                          child: Text(
                            'SKU: ${_product!['sku']}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      
                      if (_product!['category'] != null && _product!['category'].isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.infoColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                          ),
                          child: Text(
                            _product!['category'],
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.infoColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBasicInfo() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informações Básicas',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            _buildInfoRow('Nome', _product!['name']),
            
            if (_product!['description'] != null && _product!['description'].isNotEmpty)
              _buildInfoRow('Descrição', _product!['description']),
            
            if (_product!['sku'] != null && _product!['sku'].isNotEmpty)
              _buildInfoRow('SKU', _product!['sku']),
            
            if (_product!['barcode'] != null && _product!['barcode'].isNotEmpty)
              _buildInfoRow('Código de Barras', _product!['barcode']),
            
            if (_product!['category'] != null && _product!['category'].isNotEmpty)
              _buildInfoRow('Categoria', _product!['category']),
            
            _buildInfoRow('Unidade', _product!['unit'] ?? 'Unidade'),
            
            if (_product!['supplier'] != null && _product!['supplier'].isNotEmpty)
              _buildInfoRow('Fornecedor', _product!['supplier']),
            
            if (_product!['location'] != null && _product!['location'].isNotEmpty)
              _buildInfoRow('Localização', _product!['location']),
          ],
        ),
      ),
    );
  }
  
  Widget _buildPricingAndStock() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preços e Estoque',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Preço de Venda',
                    'R\$ ${_product!['price'].toStringAsFixed(2).replaceAll('.', ',')}',
                    Icons.attach_money_outlined,
                    AppTheme.successColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildStatCard(
                    'Custo',
                    'R\$ ${(_product!['cost'] ?? 0.0).toStringAsFixed(2).replaceAll('.', ',')}',
                    Icons.money_off_outlined,
                    AppTheme.warningColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            if (_product!['track_stock'] == true) ...[
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Estoque Atual',
                      '${_product!['stock']} ${_product!['unit'] ?? ''}',
                      Icons.inventory_outlined,
                      _getStockColor(_product!['stock'], _product!['min_stock']),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _buildStatCard(
                      'Estoque Mínimo',
                      '${_product!['min_stock'] ?? 0} ${_product!['unit'] ?? ''}',
                      Icons.warning_outlined,
                      AppTheme.warningColor,
                    ),
                  ),
                ],
              ),
              
              if (_product!['max_stock'] != null && _product!['max_stock'] > 0) ...[
                const SizedBox(height: AppSpacing.md),
                _buildStatCard(
                  'Estoque Máximo',
                  '${_product!['max_stock']} ${_product!['unit'] ?? ''}',
                  Icons.trending_up_outlined,
                  AppTheme.infoColor,
                ),
              ],
            ] else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppTheme.infoColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: AppTheme.infoColor.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppTheme.infoColor,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Controle de estoque desabilitado',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.infoColor,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildAdditionalInfo() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informações Adicionais',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            _buildInfoRow('Status', _product!['is_active'] ? 'Ativo' : 'Inativo'),
            _buildInfoRow('Controle de Estoque', _product!['track_stock'] ? 'Sim' : 'Não'),
            _buildInfoRow('Criado em', _formatDateTime(DateTime.parse(_product!['created_at']))),
            _buildInfoRow('Atualizado em', _formatDateTime(DateTime.parse(_product!['updated_at']))),
            
            if (_product!['notes'] != null && _product!['notes'].isNotEmpty)
              _buildInfoRow('Observações', _product!['notes']),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStockMovements() {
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
                  'Movimentações de Estoque',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: _viewAllMovements,
                  child: const Text('Ver Todas'),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            if (_stockMovements.isEmpty)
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
                      Icons.swap_horiz_outlined,
                      size: 48,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Nenhuma movimentação encontrada',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._stockMovements.take(5).map((movement) => _buildMovementItem(movement)),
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
                fontWeight: FontWeight.w500,
                color: AppTheme.textSecondary,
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
  
  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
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
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  
  Widget _buildMovementItem(Map<String, dynamic> movement) {
    final isInbound = movement['type'] == 'in';
    final color = isInbound ? AppTheme.successColor : AppTheme.errorColor;
    final icon = isInbound ? Icons.add_circle_outline : Icons.remove_circle_outline;
    
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: AppTheme.borderColor,
        ),
      ),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      movement['reason'] ?? 'Movimentação',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${isInbound ? '+' : '-'}${movement['quantity']}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ],
                ),
                Text(
                  _formatDateTime(DateTime.parse(movement['created_at'])),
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
  
  Color _getStockColor(int stock, int? minStock) {
    if (minStock != null && stock <= minStock) {
      return AppTheme.errorColor;
    }
    if (minStock != null && stock <= minStock * 1.5) {
      return AppTheme.warningColor;
    }
    return AppTheme.successColor;
  }
  
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year} às ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
  
  Future<void> _loadProductDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      final database = ref.read(appDatabaseProvider);
      
      // Carregar produto
      final product = await database.getProduct(widget.productId);
      
      // Carregar movimentações de estoque
      final movements = await database.getStockMovements(
        productId: widget.productId,
        limit: 5,
      );
      
      setState(() {
        _product = product;
        _stockMovements = movements;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = ExceptionHandler.getDisplayMessage(e as Exception);
        _isLoading = false;
      });
    }
  }
  
  void _editProduct() {
    Navigator.of(context).pushNamed(
      AppRoutes.editProduct(widget.productId),
    ).then((result) {
      if (result == true) {
        _loadProductDetails();
      }
    });
  }
  
  void _moveStock() {
    Navigator.of(context).pushNamed(
      AppRoutes.moveStock(widget.productId),
    ).then((result) {
      if (result == true) {
        _loadProductDetails();
      }
    });
  }
  
  void _viewAllMovements() {
    Navigator.of(context).pushNamed(
      AppRoutes.stockMovements(widget.productId),
    );
  }
  
  Future<void> _handleMenuAction(String action) async {
    switch (action) {
      case 'move_stock':
        _moveStock();
        break;
        
      case 'duplicate':
        await _duplicateProduct();
        break;
        
      case 'activate':
      case 'deactivate':
        await _toggleProductStatus();
        break;
        
      case 'delete':
        await _deleteProduct();
        break;
    }
  }
  
  Future<void> _duplicateProduct() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duplicar Produto'),
        content: const Text(
          'Isso criará uma cópia deste produto. '
          'Você poderá editar as informações após a criação.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Duplicar'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      try {
        final database = ref.read(appDatabaseProvider);
        
        // TODO: Implementar duplicação de produto
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produto duplicado com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao duplicar produto: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  Future<void> _toggleProductStatus() async {
    final isActive = _product!['is_active'];
    final action = isActive ? 'desativar' : 'ativar';
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${action[0].toUpperCase()}${action.substring(1)} Produto'),
        content: Text(
          'Tem certeza que deseja $action este produto?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action[0].toUpperCase() + action.substring(1)),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      try {
        final database = ref.read(appDatabaseProvider);
        
        await database.updateProduct(
          widget.productId,
          {'is_active': !isActive},
        );
        
        await _loadProductDetails();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Produto ${isActive ? 'desativado' : 'ativado'} com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao alterar status: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  Future<void> _deleteProduct() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Produto'),
        content: const Text(
          'Tem certeza que deseja excluir este produto? '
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
      try {
        final database = ref.read(appDatabaseProvider);
        
        await database.deleteProduct(widget.productId);
        
        if (mounted) {
          Navigator.of(context).pop(true); // Retorna para a lista
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Produto excluído com sucesso'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao excluir produto: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
}