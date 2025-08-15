import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/models/product.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/components/error_page.dart';

class StockMovementsPage extends ConsumerStatefulWidget {
  final String productId;
  
  const StockMovementsPage({
    super.key,
    required this.productId,
  });

  @override
  ConsumerState<StockMovementsPage> createState() => _StockMovementsPageState();
}

class _StockMovementsPageState extends ConsumerState<StockMovementsPage> {
  final _searchController = TextEditingController();
  
  Map<String, dynamic>? _product;
  List<Map<String, dynamic>> _movements = [];
  List<Map<String, dynamic>> _filteredMovements = [];
  
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedFilter = 'all';
  String _selectedSort = 'created_desc';
  
  final List<Map<String, String>> _filterOptions = [
    {'value': 'all', 'label': 'Todas'},
    {'value': 'in', 'label': 'Entradas'},
    {'value': 'out', 'label': 'Saídas'},
  ];
  
  final List<Map<String, String>> _sortOptions = [
    {'value': 'created_desc', 'label': 'Mais Recentes'},
    {'value': 'created_asc', 'label': 'Mais Antigas'},
    {'value': 'quantity_desc', 'label': 'Maior Quantidade'},
    {'value': 'quantity_asc', 'label': 'Menor Quantidade'},
  ];
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: const Text('Movimentações de Estoque'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    if (_errorMessage != null) {
      return ErrorPage(
        customMessage: _errorMessage!,
        onRetry: _loadData,
      );
    }
    
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Movimentações de Estoque'),
        actions: [
          IconButton(
            onPressed: _showSortOptions,
            icon: const Icon(Icons.sort_outlined),
            tooltip: 'Ordenar',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: Column(
          children: [
            // Informações do Produto
            if (_product != null) _buildProductHeader(),
            
            // Barra de Pesquisa e Filtros
            _buildSearchAndFilters(),
            
            // Lista de Movimentações
            Expanded(
              child: _buildMovementsList(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addMovement,
        icon: const Icon(Icons.swap_horiz_outlined),
        label: const Text('Nova Movimentação'),
      ),
    );
  }
  
  Widget _buildProductHeader() {
    return Container(
      margin: const EdgeInsets.all(AppSpacing.md),
      child: Card(
        elevation: AppElevation.sm,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              // Imagem do Produto
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: Colors.grey[300]!,
                  ),
                ),
                child: _product!['image_url'] != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm - 1),
                        child: Image.network(
                          _product!['image_url'],
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.inventory_2_outlined,
                              size: 30,
                              color: AppTheme.textSecondary,
                            );
                          },
                        ),
                      )
                    : Icon(
                        Icons.inventory_2_outlined,
                        size: 30,
                        color: AppTheme.textSecondary,
                      ),
              ),
              
              const SizedBox(width: AppSpacing.md),
              
              // Informações do Produto
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _product!['name'],
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    
                    if (_product!['sku'] != null && _product!['sku'].isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'SKU: ${_product!['sku']}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    
                    const SizedBox(height: AppSpacing.sm),
                    
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: _getStockColor().withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                          ),
                          child: Text(
                            'Estoque: ${_product!['stock']} ${_product!['unit'] ?? ''}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: _getStockColor(),
                              fontWeight: FontWeight.w600,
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
                            color: AppTheme.infoColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                          ),
                          child: Text(
                            '${_movements.length} movimentações',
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
      ),
    );
  }
  
  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        children: [
          // Barra de Pesquisa
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Pesquisar por motivo ou observações...',
              prefixIcon: Icon(Icons.search_outlined),
            ),
            onChanged: (value) {
              _filterMovements();
            },
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          // Filtros
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filterOptions.map((filter) {
                final isSelected = _selectedFilter == filter['value'];
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: FilterChip(
                    label: Text(filter['label']!),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedFilter = filter['value']!;
                      });
                      _filterMovements();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
  
  Widget _buildMovementsList() {
    if (_filteredMovements.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.swap_horiz_outlined,
                size: 64,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                _movements.isEmpty 
                    ? 'Nenhuma movimentação encontrada'
                    : 'Nenhuma movimentação corresponde aos filtros',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _movements.isEmpty
                    ? 'As movimentações de estoque aparecerão aqui'
                    : 'Tente ajustar os filtros de pesquisa',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      itemCount: _filteredMovements.length,
      itemBuilder: (context, index) {
        final movement = _filteredMovements[index];
        return _buildMovementCard(movement);
      },
    );
  }
  
  Widget _buildMovementCard(Map<String, dynamic> movement) {
    final isInbound = movement['type'] == 'in';
    final color = isInbound ? AppTheme.successColor : AppTheme.errorColor;
    final icon = isInbound ? Icons.add_circle_outline : Icons.remove_circle_outline;
    final prefix = isInbound ? '+' : '-';
    
    return Card(
      elevation: AppElevation.xs,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            // Ícone da Movimentação
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            
            const SizedBox(width: AppSpacing.md),
            
            // Informações da Movimentação
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          movement['reason'] ?? 'Movimentação',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '$prefix${movement['quantity']} ${_product!['unit'] ?? ''}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: AppSpacing.xs),
                  
                  Text(
                    _formatDateTime(DateTime.parse(movement['created_at'])),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  
                  if (movement['notes'] != null && movement['notes'].isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      movement['notes'],
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
  
  Color _getStockColor() {
    if (_product == null) return AppTheme.textSecondary;
    
    final stock = _product!['stock'] ?? 0;
    final minStock = _product!['min_stock'];
    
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
  
  void _filterMovements() {
    setState(() {
      _filteredMovements = _movements.where((movement) {
        // Filtro por tipo
        if (_selectedFilter != 'all' && movement['type'] != _selectedFilter) {
          return false;
        }
        
        // Filtro por pesquisa
        final searchTerm = _searchController.text.toLowerCase();
        if (searchTerm.isNotEmpty) {
          final reason = (movement['reason'] ?? '').toLowerCase();
          final notes = (movement['notes'] ?? '').toLowerCase();
          
          if (!reason.contains(searchTerm) && !notes.contains(searchTerm)) {
            return false;
          }
        }
        
        return true;
      }).toList();
      
      // Aplicar ordenação
      _sortMovements();
    });
  }
  
  void _sortMovements() {
    _filteredMovements.sort((a, b) {
      switch (_selectedSort) {
        case 'created_asc':
          return DateTime.parse(a['created_at']).compareTo(DateTime.parse(b['created_at']));
        case 'created_desc':
          return DateTime.parse(b['created_at']).compareTo(DateTime.parse(a['created_at']));
        case 'quantity_asc':
          return a['quantity'].compareTo(b['quantity']);
        case 'quantity_desc':
          return b['quantity'].compareTo(a['quantity']);
        default:
          return DateTime.parse(b['created_at']).compareTo(DateTime.parse(a['created_at']));
      }
    });
  }
  
  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ordenar por',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            ..._sortOptions.map((option) {
              return ListTile(
                title: Text(option['label']!),
                leading: Radio<String>(
                  value: option['value']!,
                  groupValue: _selectedSort,
                  onChanged: (value) {
                    setState(() {
                      _selectedSort = value!;
                    });
                    _filterMovements();
                    Navigator.of(context).pop();
                  },
                ),
                onTap: () {
                  setState(() {
                    _selectedSort = option['value']!;
                  });
                  _filterMovements();
                  Navigator.of(context).pop();
                },
              );
            }),
            
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
  
  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      final database = ref.read(appDatabaseProvider);
      
      // Carregar produto
      final product = await database.getProduct(widget.productId);
      
      // Carregar movimentações
      final movements = await database.getStockMovements(
        productId: widget.productId,
      );
      
      setState(() {
        _product = product;
        _movements = movements;
        _isLoading = false;
      });
      
      _filterMovements();
    } catch (e) {
      setState(() {
        _errorMessage = ExceptionHandler.getDisplayMessage(e as Exception);
        _isLoading = false;
      });
    }
  }
  
  void _addMovement() {
    Navigator.of(context).pushNamed(
      AppRoutes.moveStock(widget.productId),
    ).then((result) {
      if (result == true) {
        _loadData();
      }
    });
  }
}