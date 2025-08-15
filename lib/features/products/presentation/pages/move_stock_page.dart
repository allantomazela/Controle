import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/models/product.dart';
import '../../../../shared/components/error_page.dart';

class MoveStockPage extends ConsumerStatefulWidget {
  final String productId;
  
  const MoveStockPage({
    super.key,
    required this.productId,
  });

  @override
  ConsumerState<MoveStockPage> createState() => _MoveStockPageState();
}

class _MoveStockPageState extends ConsumerState<MoveStockPage> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _reasonController = TextEditingController();
  final _notesController = TextEditingController();
  
  Map<String, dynamic>? _product;
  String _movementType = 'in'; // 'in' ou 'out'
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  
  final List<String> _inReasons = [
    'Compra',
    'Devolução de cliente',
    'Ajuste de inventário',
    'Transferência de entrada',
    'Produção',
    'Outros',
  ];
  
  final List<String> _outReasons = [
    'Venda',
    'Devolução para fornecedor',
    'Perda/Avaria',
    'Transferência de saída',
    'Uso interno',
    'Outros',
  ];
  
  @override
  void initState() {
    super.initState();
    _loadProduct();
  }
  
  @override
  void dispose() {
    _quantityController.dispose();
    _reasonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: const Text('Movimentar Estoque'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    if (_errorMessage != null) {
      return ErrorPage(
        error: _errorMessage!,
        onRetry: _loadProduct,
      );
    }
    
    if (_product == null) {
      return const ErrorPage(
        error: 'Produto não encontrado',
      );
    }
    
    if (_product!['track_stock'] != true) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: const Text('Movimentar Estoque'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 64,
                  color: AppTheme.warningColor,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Controle de Estoque Desabilitado',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Este produto não possui controle de estoque habilitado. '
                  'Para movimentar o estoque, primeiro habilite o controle '
                  'nas configurações do produto.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Voltar'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Movimentar Estoque'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveMovement,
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
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Informações do Produto
              _buildProductInfo(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Tipo de Movimentação
              _buildMovementType(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Quantidade
              _buildQuantitySection(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Motivo
              _buildReasonSection(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Observações
              _buildNotesSection(),
              
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildProductInfo() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Produto',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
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
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildMovementType() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tipo de Movimentação',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: _buildMovementTypeCard(
                    'in',
                    'Entrada',
                    'Adicionar ao estoque',
                    Icons.add_circle_outline,
                    AppTheme.successColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildMovementTypeCard(
                    'out',
                    'Saída',
                    'Remover do estoque',
                    Icons.remove_circle_outline,
                    AppTheme.errorColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildMovementTypeCard(
    String type,
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    final isSelected = _movementType == type;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _movementType = type;
          _reasonController.clear(); // Limpar motivo ao trocar tipo
        });
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? color : AppTheme.textSecondary,
              size: 32,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: isSelected ? color : AppTheme.textPrimary,
              ),
            ),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildQuantitySection() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quantidade',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _quantityController,
              decoration: InputDecoration(
                labelText: 'Quantidade *',
                hintText: '0',
                prefixIcon: Icon(
                  _movementType == 'in' 
                      ? Icons.add_circle_outline 
                      : Icons.remove_circle_outline,
                  color: _movementType == 'in' 
                      ? AppTheme.successColor 
                      : AppTheme.errorColor,
                ),
                suffixText: _product!['unit'] ?? '',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Quantidade é obrigatória';
                }
                final quantity = int.tryParse(value);
                if (quantity == null || quantity <= 0) {
                  return 'Quantidade deve ser maior que zero';
                }
                
                // Verificar se há estoque suficiente para saída
                if (_movementType == 'out') {
                  final currentStock = _product!['stock'] ?? 0;
                  if (quantity > currentStock) {
                    return 'Quantidade maior que o estoque disponível ($currentStock)';
                  }
                }
                
                return null;
              },
              onChanged: (value) {
                setState(() {}); // Para atualizar a previsão
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            // Previsão do estoque após movimentação
            if (_quantityController.text.isNotEmpty)
              Container(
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
                    Expanded(
                      child: Text(
                        'Estoque após movimentação: ${_calculateNewStock()} ${_product!['unit'] ?? ''}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.infoColor,
                          fontWeight: FontWeight.w500,
                        ),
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
  
  Widget _buildReasonSection() {
    final reasons = _movementType == 'in' ? _inReasons : _outReasons;
    
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Motivo',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            DropdownButtonFormField<String>(
              value: reasons.contains(_reasonController.text) 
                  ? _reasonController.text 
                  : null,
              decoration: const InputDecoration(
                labelText: 'Selecione o motivo *',
                prefixIcon: Icon(Icons.assignment_outlined),
              ),
              items: reasons.map((reason) {
                return DropdownMenuItem(
                  value: reason,
                  child: Text(reason),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _reasonController.text = value ?? '';
                });
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Motivo é obrigatório';
                }
                return null;
              },
            ),
            
            // Campo personalizado se "Outros" for selecionado
            if (_reasonController.text == 'Outros') ...[
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Especifique o motivo *',
                  hintText: 'Digite o motivo da movimentação',
                  prefixIcon: Icon(Icons.edit_outlined),
                ),
                validator: (value) {
                  if (_reasonController.text == 'Outros' && 
                      (value == null || value.trim().isEmpty)) {
                    return 'Especifique o motivo';
                  }
                  return null;
                },
                onChanged: (value) {
                  // Atualizar o motivo com o valor personalizado
                  if (value.trim().isNotEmpty) {
                    _reasonController.text = value.trim();
                  }
                },
              ),
            ],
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
            Text(
              'Observações',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Observações (opcional)',
                hintText: 'Informações adicionais sobre a movimentação',
                prefixIcon: Icon(Icons.note_outlined),
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }
  
  Color _getStockColor() {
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
  
  int _calculateNewStock() {
    final currentStock = _product!['stock'] ?? 0;
    final quantity = int.tryParse(_quantityController.text) ?? 0;
    
    if (_movementType == 'in') {
      return currentStock + quantity;
    } else {
      return currentStock - quantity;
    }
  }
  
  Future<void> _loadProduct() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      final database = ref.read(appDatabaseProvider);
      final product = await database.getProduct(widget.productId);
      
      setState(() {
        _product = product;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = ExceptionHandler.getDisplayMessage(e as Exception);
        _isLoading = false;
      });
    }
  }
  
  Future<void> _saveMovement() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isSaving = true;
    });
    
    try {
      final database = ref.read(appDatabaseProvider);
      final quantity = int.parse(_quantityController.text);
      final newStock = _calculateNewStock();
      
      // Criar movimentação de estoque
      await database.createStockMovement({
        'product_id': widget.productId,
        'type': _movementType,
        'quantity': quantity,
        'reason': _reasonController.text,
        'notes': _notesController.text.trim().isEmpty 
            ? null 
            : _notesController.text.trim(),
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // Atualizar estoque do produto
      await database.updateProduct(widget.productId, {
        'stock': newStock,
        'updated_at': DateTime.now().toIso8601String(),
      });
      
      if (mounted) {
        Navigator.of(context).pop(true);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Movimentação realizada com sucesso\n'
              'Estoque atualizado: $newStock ${_product!['unit'] ?? ''}',
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao realizar movimentação: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }
}