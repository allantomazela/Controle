import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/database.dart';
import '../../../../core/models/product.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../shared/components/error_page.dart';

class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});

  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  final _searchController = TextEditingController();
  
  bool _isLoading = true;
  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  String? _errorMessage;
  String _selectedFilter = 'all'; // all, active, inactive, low_stock
  String _selectedSort = 'name'; // name, stock, price, created
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _searchController.addListener(_filterProducts);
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
          
          // Lista de produtos
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? InlineErrorWidget(
                        customMessage: _errorMessage,
                        onRetry: _loadProducts,
                      )
                    : _buildProductsList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('${AppRoutes.inventory}/add'),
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
              hintText: 'Buscar produtos...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _filterProducts();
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
                child: _buildFilterChip(),
              ),
              const SizedBox(width: AppSpacing.sm),
              
              // Ordenação
              _buildSortButton(),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildFilterChip() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildChip(
            label: 'Todos',
            value: 'all',
            count: _products.length,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildChip(
            label: 'Ativos',
            value: 'active',
            count: _products.where((p) => p.isActive).length,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildChip(
            label: 'Inativos',
            value: 'inactive',
            count: _products.where((p) => !p.isActive).length,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildChip(
            label: 'Estoque Baixo',
            value: 'low_stock',
            count: _products.where((p) => p.stock <= p.minStock).length,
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
        _filterProducts();
      },
      backgroundColor: AppTheme.backgroundColor,
      selectedColor: AppTheme.primaryColor.withOpacity(0.2),
      checkmarkColor: AppTheme.primaryColor,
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
            _sortAscending = true;
          }
        });
        _filterProducts();
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'name',
          child: Text('Nome'),
        ),
        const PopupMenuItem(
          value: 'stock',
          child: Text('Estoque'),
        ),
        const PopupMenuItem(
          value: 'price',
          child: Text('Preço'),
        ),
        const PopupMenuItem(
          value: 'created',
          child: Text('Data de Criação'),
        ),
      ],
    );
  }
  
  Widget _buildProductsList() {
    if (_filteredProducts.isEmpty) {
      return EmptyStateWidget(
        title: 'Nenhum produto encontrado',
        message: _searchController.text.isNotEmpty
            ? 'Tente ajustar os filtros de busca'
            : 'Adicione seu primeiro produto para começar',
        icon: Icons.inventory_2_outlined,
        actionLabel: 'Adicionar Produto',
        onAction: () => context.push('${AppRoutes.inventory}/add'),
      );
    }
    
    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _filteredProducts.length,
        itemBuilder: (context, index) {
          final product = _filteredProducts[index];
          return _buildProductCard(product);
        },
      ),
    );
  }
  
  Widget _buildProductCard(Product product) {
    final isLowStock = product.stock <= product.minStock;
    final stockColor = isLowStock ? AppTheme.errorColor : AppTheme.successColor;
    
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      elevation: AppElevation.sm,
      child: InkWell(
        onTap: () => context.push('${AppRoutes.inventory}/${product.id}'),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header do produto
              Row(
                children: [
                  // Imagem do produto
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: product.imageUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            child: Image.network(
                              product.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Icon(
                                  Icons.image_not_supported_outlined,
                                  color: AppTheme.textHint,
                                );
                              },
                            ),
                          )
                        : Icon(
                            Icons.inventory_2_outlined,
                            color: AppTheme.primaryColor,
                            size: 30,
                          ),
                  ),
                  
                  const SizedBox(width: AppSpacing.md),
                  
                  // Informações do produto
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                product.name,
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!product.isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.errorColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                ),
                                child: Text(
                                  'Inativo',
                                  style: TextStyle(
                                    color: AppTheme.errorColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        
                        if (product.sku.isNotEmpty) ...
                          [
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'SKU: ${product.sku}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        
                        const SizedBox(height: AppSpacing.xs),
                        
                        Row(
                          children: [
                            Text(
                              'R\$ ${product.price.toStringAsFixed(2)}',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: stockColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Text(
                                'Estoque: ${product.stock}',
                                style: TextStyle(
                                  color: stockColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Ações
                  PopupMenuButton<String>(
                    onSelected: (value) => _handleProductAction(value, product),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'view',
                        child: ListTile(
                          leading: Icon(Icons.visibility_outlined),
                          title: Text('Ver Detalhes'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Editar'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'movement',
                        child: ListTile(
                          leading: Icon(Icons.swap_horiz_outlined),
                          title: Text('Movimentar Estoque'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: product.isActive ? 'deactivate' : 'activate',
                        child: ListTile(
                          leading: Icon(
                            product.isActive
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          title: Text(product.isActive ? 'Desativar' : 'Ativar'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              
              // Categoria e localização
              if (product.category.isNotEmpty || product.location.isNotEmpty) ...
                [
                  const SizedBox(height: AppSpacing.sm),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  
                  Row(
                    children: [
                      if (product.category.isNotEmpty) ...
                        [
                          Icon(
                            Icons.category_outlined,
                            size: 16,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            product.category,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      
                      if (product.category.isNotEmpty && product.location.isNotEmpty)
                        const SizedBox(width: AppSpacing.md),
                      
                      if (product.location.isNotEmpty) ...
                        [
                          Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            product.location,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                    ],
                  ),
                ],
            ],
          ),
        ),
      ),
    );
  }
  
  void _handleProductAction(String action, Product product) {
    switch (action) {
      case 'view':
        context.push('${AppRoutes.inventory}/${product.id}');
        break;
      case 'edit':
        context.push('${AppRoutes.inventory}/${product.id}/edit');
        break;
      case 'movement':
        context.push('${AppRoutes.inventory}/${product.id}/movement');
        break;
      case 'activate':
      case 'deactivate':
        _toggleProductStatus(product);
        break;
    }
  }
  
  Future<void> _toggleProductStatus(Product product) async {
    try {
      // TODO: Implementar updateProduct via Supabase
      // await supabase.from('products').update({
      //   'is_active': !product.isActive
      // }).eq('id', product.id);
      
      _loadProducts();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              product.isActive
                  ? 'Produto desativado com sucesso'
                  : 'Produto ativado com sucesso',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao alterar status do produto: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // TODO: Implementar getAllProducts via Supabase
      // final products = await supabase.from('products').select();
      final products = <Product>[]; // Mock temporário
      
      setState(() {
        _products = products;
        _isLoading = false;
      });
      
      _filterProducts();
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar produtos: ${e.toString()}';
        _isLoading = false;
      });
    }
  }
  
  void _filterProducts() {
    List<Product> filtered = List.from(_products);
    
    // Filtrar por status
    switch (_selectedFilter) {
      case 'active':
        filtered = filtered.where((p) => p.isActive).toList();
        break;
      case 'inactive':
        filtered = filtered.where((p) => !p.isActive).toList();
        break;
      case 'low_stock':
        filtered = filtered.where((p) => p.stock <= p.minStock).toList();
        break;
    }
    
    // Filtrar por busca
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((p) {
        return p.name.toLowerCase().contains(query) ||
               p.sku.toLowerCase().contains(query) ||
               p.category.toLowerCase().contains(query) ||
               (p.barcode?.toLowerCase().contains(query) ?? false);
      }).toList();
    }
    
    // Ordenar
    filtered.sort((a, b) {
      int comparison;
      
      switch (_selectedSort) {
        case 'name':
          comparison = a.name.compareTo(b.name);
          break;
        case 'stock':
          comparison = a.stock.compareTo(b.stock);
          break;
        case 'price':
          comparison = a.price.compareTo(b.price);
          break;
        case 'created':
          comparison = a.createdAt.compareTo(b.createdAt);
          break;
        default:
          comparison = 0;
      }
      
      return _sortAscending ? comparison : -comparison;
    });
    
    setState(() {
      _filteredProducts = filtered;
    });
  }
}