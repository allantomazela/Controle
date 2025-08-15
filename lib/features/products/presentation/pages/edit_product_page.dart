import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/models/product.dart';
import '../../../../shared/components/error_page.dart';

class EditProductPage extends ConsumerStatefulWidget {
  final String productId;
  
  const EditProductPage({
    super.key,
    required this.productId,
  });

  @override
  ConsumerState<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends ConsumerState<EditProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _skuController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _priceController = TextEditingController();
  final _costController = TextEditingController();
  final _stockController = TextEditingController();
  final _minStockController = TextEditingController();
  final _maxStockController = TextEditingController();
  final _locationController = TextEditingController();
  final _supplierController = TextEditingController();
  final _notesController = TextEditingController();
  
  Map<String, dynamic>? _originalProduct;
  String? _selectedCategory;
  String? _selectedUnit;
  bool _isActive = true;
  bool _trackStock = true;
  File? _selectedImage;
  String? _currentImageUrl;
  
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  
  final List<String> _categories = [
    'Eletrônicos',
    'Roupas',
    'Casa e Jardim',
    'Esportes',
    'Livros',
    'Beleza',
    'Automotivo',
    'Alimentação',
    'Outros',
  ];
  
  final List<String> _units = [
    'Unidade',
    'Quilograma',
    'Grama',
    'Litro',
    'Mililitro',
    'Metro',
    'Centímetro',
    'Caixa',
    'Pacote',
  ];
  
  @override
  void initState() {
    super.initState();
    _loadProduct();
  }
  
  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _skuController.dispose();
    _barcodeController.dispose();
    _priceController.dispose();
    _costController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    _maxStockController.dispose();
    _locationController.dispose();
    _supplierController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: const Text('Editar Produto'),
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
    
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Editar Produto'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveProduct,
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
              // Imagem do Produto
              _buildImageSection(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Informações Básicas
              _buildBasicInfoSection(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Preços
              _buildPricingSection(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Estoque
              _buildStockSection(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Informações Adicionais
              _buildAdditionalInfoSection(),
              
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildImageSection() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Imagem do Produto',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: Colors.grey[300]!,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md - 1),
                          child: Image.file(
                            _selectedImage!,
                            fit: BoxFit.cover,
                          ),
                        )
                      : _currentImageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.md - 1),
                              child: Image.network(
                                _currentImageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return _buildImagePlaceholder();
                                },
                              ),
                            )
                          : _buildImagePlaceholder(),
                ),
              ),
            ),
            
            const SizedBox(height: AppSpacing.sm),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Alterar Imagem'),
                ),
                
                if (_selectedImage != null || _currentImageUrl != null) ...[
                  const SizedBox(width: AppSpacing.md),
                  TextButton.icon(
                    onPressed: _removeImage,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remover'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.errorColor,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildImagePlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 48,
          color: AppTheme.textSecondary,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Adicionar Imagem',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
  
  Widget _buildBasicInfoSection() {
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
            
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nome do Produto *',
                hintText: 'Digite o nome do produto',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nome é obrigatório';
                }
                return null;
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descrição',
                hintText: 'Digite a descrição do produto',
                prefixIcon: Icon(Icons.description_outlined),
              ),
              maxLines: 3,
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _skuController,
                    decoration: const InputDecoration(
                      labelText: 'SKU',
                      hintText: 'Código do produto',
                      prefixIcon: Icon(Icons.qr_code_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _barcodeController,
                    decoration: const InputDecoration(
                      labelText: 'Código de Barras',
                      hintText: 'Código de barras',
                      prefixIcon: Icon(Icons.barcode_reader),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Categoria',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: _categories.map((category) {
                      return DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCategory = value;
                      });
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedUnit,
                    decoration: const InputDecoration(
                      labelText: 'Unidade *',
                      prefixIcon: Icon(Icons.straighten_outlined),
                    ),
                    items: _units.map((unit) {
                      return DropdownMenuItem(
                        value: unit,
                        child: Text(unit),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedUnit = value;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Unidade é obrigatória';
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
  
  Widget _buildPricingSection() {
    return Card(
      elevation: AppElevation.sm,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preços',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    decoration: const InputDecoration(
                      labelText: 'Preço de Venda *',
                      hintText: '0,00',
                      prefixIcon: Icon(Icons.attach_money_outlined),
                      prefixText: 'R\$ ',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d+[,.]?\d{0,2}')),
                    ],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Preço é obrigatório';
                      }
                      final price = double.tryParse(value.replaceAll(',', '.'));
                      if (price == null || price <= 0) {
                        return 'Preço deve ser maior que zero';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _costController,
                    decoration: const InputDecoration(
                      labelText: 'Custo',
                      hintText: '0,00',
                      prefixIcon: Icon(Icons.money_off_outlined),
                      prefixText: 'R\$ ',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d+[,.]?\d{0,2}')),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            // Margem de Lucro
            if (_priceController.text.isNotEmpty && _costController.text.isNotEmpty)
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
                      Icons.trending_up_outlined,
                      color: AppTheme.infoColor,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Margem de Lucro: ${_calculateProfitMargin()}%',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.infoColor,
                        fontWeight: FontWeight.w500,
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
  
  Widget _buildStockSection() {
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
                  'Controle de Estoque',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Switch(
                  value: _trackStock,
                  onChanged: (value) {
                    setState(() {
                      _trackStock = value;
                    });
                  },
                ),
              ],
            ),
            
            if (_trackStock) ...[
              const SizedBox(height: AppSpacing.md),
              
              TextFormField(
                controller: _stockController,
                decoration: const InputDecoration(
                  labelText: 'Estoque Atual *',
                  hintText: '0',
                  prefixIcon: Icon(Icons.inventory_outlined),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                validator: _trackStock ? (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Estoque é obrigatório';
                  }
                  final stock = int.tryParse(value);
                  if (stock == null || stock < 0) {
                    return 'Estoque deve ser um número válido';
                  }
                  return null;
                } : null,
              ),
              
              const SizedBox(height: AppSpacing.md),
              
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _minStockController,
                      decoration: const InputDecoration(
                        labelText: 'Estoque Mínimo',
                        hintText: '0',
                        prefixIcon: Icon(Icons.warning_outlined),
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
                      controller: _maxStockController,
                      decoration: const InputDecoration(
                        labelText: 'Estoque Máximo',
                        hintText: '0',
                        prefixIcon: Icon(Icons.trending_up_outlined),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                    ),
                  ),
                ],
              ),
            ] else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                margin: const EdgeInsets.only(top: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: AppTheme.warningColor.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppTheme.warningColor,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Controle de estoque desabilitado',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.warningColor,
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
  
  Widget _buildAdditionalInfoSection() {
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
            
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Localização',
                      hintText: 'Ex: Prateleira A1',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _supplierController,
                    decoration: const InputDecoration(
                      labelText: 'Fornecedor',
                      hintText: 'Nome do fornecedor',
                      prefixIcon: Icon(Icons.business_outlined),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Observações',
                hintText: 'Informações adicionais sobre o produto',
                prefixIcon: Icon(Icons.note_outlined),
              ),
              maxLines: 3,
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Produto Ativo',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Switch(
                  value: _isActive,
                  onChanged: (value) {
                    setState(() {
                      _isActive = value;
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  String _calculateProfitMargin() {
    final priceText = _priceController.text.replaceAll(',', '.');
    final costText = _costController.text.replaceAll(',', '.');
    
    final price = double.tryParse(priceText);
    final cost = double.tryParse(costText);
    
    if (price != null && cost != null && price > 0) {
      final margin = ((price - cost) / price) * 100;
      return margin.toStringAsFixed(1);
    }
    
    return '0.0';
  }
  
  Future<void> _loadProduct() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      final database = ref.read(appDatabaseProvider);
      final product = await database.getProduct(widget.productId);
      
      if (product == null) {
        setState(() {
          _errorMessage = 'Produto não encontrado';
          _isLoading = false;
        });
        return;
      }
      
      setState(() {
        _originalProduct = product;
        _nameController.text = product['name'] ?? '';
        _descriptionController.text = product['description'] ?? '';
        _skuController.text = product['sku'] ?? '';
        _barcodeController.text = product['barcode'] ?? '';
        _priceController.text = product['price']?.toString().replaceAll('.', ',') ?? '';
        _costController.text = product['cost']?.toString().replaceAll('.', ',') ?? '';
        _stockController.text = product['stock']?.toString() ?? '0';
        _minStockController.text = product['min_stock']?.toString() ?? '';
        _maxStockController.text = product['max_stock']?.toString() ?? '';
        _locationController.text = product['location'] ?? '';
        _supplierController.text = product['supplier'] ?? '';
        _notesController.text = product['notes'] ?? '';
        _selectedCategory = product['category'];
        _selectedUnit = product['unit'] ?? 'Unidade';
        _isActive = product['is_active'] ?? true;
        _trackStock = product['track_stock'] ?? true;
        _currentImageUrl = product['image_url'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = ExceptionHandler.getDisplayMessage(e as Exception);
        _isLoading = false;
      });
    }
  }
  
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );
    
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }
  
  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _currentImageUrl = null;
    });
  }
  
  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isSaving = true;
    });
    
    try {
      final database = ref.read(appDatabaseProvider);
      
      // Preparar dados do produto
      final productData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty 
            ? null 
            : _descriptionController.text.trim(),
        'sku': _skuController.text.trim().isEmpty 
            ? null 
            : _skuController.text.trim(),
        'barcode': _barcodeController.text.trim().isEmpty 
            ? null 
            : _barcodeController.text.trim(),
        'price': double.parse(_priceController.text.replaceAll(',', '.')),
        'cost': _costController.text.trim().isEmpty 
            ? null 
            : double.parse(_costController.text.replaceAll(',', '.')),
        'category': _selectedCategory,
        'unit': _selectedUnit,
        'location': _locationController.text.trim().isEmpty 
            ? null 
            : _locationController.text.trim(),
        'supplier': _supplierController.text.trim().isEmpty 
            ? null 
            : _supplierController.text.trim(),
        'notes': _notesController.text.trim().isEmpty 
            ? null 
            : _notesController.text.trim(),
        'is_active': _isActive,
        'track_stock': _trackStock,
        'updated_at': DateTime.now().toIso8601String(),
      };
      
      // Adicionar campos de estoque se o controle estiver habilitado
      if (_trackStock) {
        final newStock = int.parse(_stockController.text);
        final oldStock = _originalProduct?['stock'] ?? 0;
        
        productData['stock'] = newStock;
        productData['min_stock'] = _minStockController.text.trim().isEmpty 
            ? null 
            : int.parse(_minStockController.text);
        productData['max_stock'] = _maxStockController.text.trim().isEmpty 
            ? null 
            : int.parse(_maxStockController.text);
        
        // Se o estoque mudou, criar movimentação
        if (newStock != oldStock) {
          final difference = newStock - oldStock;
          await database.createStockMovement({
            'product_id': widget.productId,
            'type': difference > 0 ? 'in' : 'out',
            'quantity': difference.abs(),
            'reason': 'Ajuste manual - Edição de produto',
            'created_at': DateTime.now().toIso8601String(),
          });
        }
      } else {
        productData['stock'] = null;
        productData['min_stock'] = null;
        productData['max_stock'] = null;
      }
      
      // TODO: Implementar upload de imagem se necessário
      if (_selectedImage != null) {
        // Aqui seria implementado o upload da imagem
        // productData['image_url'] = uploadedImageUrl;
      } else if (_currentImageUrl == null) {
        productData['image_url'] = null;
      }
      
      // Atualizar produto
      await database.updateProduct(widget.productId, productData);
      
      if (mounted) {
        Navigator.of(context).pop(true);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produto atualizado com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao salvar produto: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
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