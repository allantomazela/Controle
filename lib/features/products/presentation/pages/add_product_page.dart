import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/models/product.dart';

class AddProductPage extends ConsumerStatefulWidget {
  const AddProductPage({super.key});

  @override
  ConsumerState<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends ConsumerState<AddProductPage> {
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
  
  bool _isActive = true;
  bool _trackStock = true;
  bool _isSaving = false;
  String? _selectedCategory;
  String? _selectedUnit;
  File? _selectedImage;
  
  final List<String> _categories = [
    'Eletrônicos',
    'Roupas',
    'Casa e Jardim',
    'Esportes',
    'Livros',
    'Beleza',
    'Automotivo',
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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Adicionar Produto'),
        actions: [
          IconButton(
            onPressed: _isSaving ? null : _saveProduct,
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            tooltip: 'Salvar produto',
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
              
              const SizedBox(height: AppSpacing.xl),
              
              // Informações Básicas
              _buildBasicInfoSection(),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Preços e Custos
              _buildPricingSection(),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Estoque
              _buildStockSection(),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Informações Adicionais
              _buildAdditionalInfoSection(),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Botão Salvar
              _buildSaveButton(),
              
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
                      width: 2,
                    ),
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md - 2),
                          child: Image.file(
                            _selectedImage!,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              size: 48,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Adicionar Foto',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            
            if (_selectedImage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _selectedImage = null;
                    });
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remover Imagem'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.errorColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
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
                if (value.trim().length < 2) {
                  return 'Nome deve ter pelo menos 2 caracteres';
                }
                return null;
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descrição',
                hintText: 'Descrição detalhada do produto',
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
                    textCapitalization: TextCapitalization.characters,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _barcodeController,
                    decoration: const InputDecoration(
                      labelText: 'Código de Barras',
                      hintText: 'EAN/UPC',
                      prefixIcon: Icon(Icons.barcode_reader),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
            
            const SizedBox(height: AppSpacing.md),
            
            SwitchListTile(
              title: const Text('Produto Ativo'),
              subtitle: const Text('Produto disponível para venda'),
              value: _isActive,
              onChanged: (value) {
                setState(() {
                  _isActive = value;
                });
              },
              contentPadding: EdgeInsets.zero,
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
              'Preços e Custos',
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Margem de Lucro:',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      _calculateProfitMargin(),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.successColor,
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
            Text(
              'Controle de Estoque',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            SwitchListTile(
              title: const Text('Controlar Estoque'),
              subtitle: const Text('Ativar controle de estoque para este produto'),
              value: _trackStock,
              onChanged: (value) {
                setState(() {
                  _trackStock = value;
                });
              },
              contentPadding: EdgeInsets.zero,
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
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: AppSpacing.md),
              
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Localização',
                  hintText: 'Ex: Prateleira A1, Setor B',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
            ],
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
            
            TextFormField(
              controller: _supplierController,
              decoration: const InputDecoration(
                labelText: 'Fornecedor',
                hintText: 'Nome do fornecedor',
                prefixIcon: Icon(Icons.business_outlined),
              ),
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
          ],
        ),
      ),
    );
  }
  
  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : _saveProduct,
        icon: _isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.save_outlined),
        label: Text(_isSaving ? 'Salvando...' : 'Salvar Produto'),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        ),
      ),
    );
  }
  
  String _calculateProfitMargin() {
    final priceText = _priceController.text.replaceAll(',', '.');
    final costText = _costController.text.replaceAll(',', '.');
    
    final price = double.tryParse(priceText);
    final cost = double.tryParse(costText);
    
    if (price != null && cost != null && cost > 0) {
      final margin = ((price - cost) / cost) * 100;
      return '${margin.toStringAsFixed(1)}%';
    }
    
    return '0.0%';
  }
  
  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      
      final XFile? image = await showDialog<XFile?>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Escolher Imagem'),
          content: const Text('Como você gostaria de adicionar uma imagem?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                final image = await picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 800,
                  maxHeight: 800,
                  imageQuality: 80,
                );
                if (context.mounted) {
                  Navigator.of(context).pop(image);
                }
              },
              child: const Text('Galeria'),
            ),
            ElevatedButton(
              onPressed: () async {
                final image = await picker.pickImage(
                  source: ImageSource.camera,
                  maxWidth: 800,
                  maxHeight: 800,
                  imageQuality: 80,
                );
                if (context.mounted) {
                  Navigator.of(context).pop(image);
                }
              },
              child: const Text('Câmera'),
            ),
          ],
        ),
      );
      
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao selecionar imagem: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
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
      
      // Converter valores
      final price = double.parse(_priceController.text.replaceAll(',', '.'));
      final cost = _costController.text.isNotEmpty 
          ? double.parse(_costController.text.replaceAll(',', '.'))
          : 0.0;
      final stock = _trackStock && _stockController.text.isNotEmpty
          ? int.parse(_stockController.text)
          : 0;
      final minStock = _minStockController.text.isNotEmpty
          ? int.parse(_minStockController.text)
          : 0;
      final maxStock = _maxStockController.text.isNotEmpty
          ? int.parse(_maxStockController.text)
          : 0;
      
      // TODO: Upload da imagem se selecionada
      String? imageUrl;
      if (_selectedImage != null) {
        // imageUrl = await uploadProductImage(_selectedImage!);
      }
      
      // TODO: Implementar createProduct via Supabase
      // final response = await supabase.from('products').insert({
      //   'name': _nameController.text.trim(),
      //   'description': _descriptionController.text.trim(),
      //   'sku': _skuController.text.trim(),
      //   'barcode': _barcodeController.text.trim(),
      //   'price': price,
      //   'cost': cost,
      //   'stock': stock,
      //   'min_stock': minStock,
      //   'max_stock': maxStock,
      // }).select().single();
      // final productId = response['id'];
      final productId = 'temp_id'; // Mock temporário
      
      // TODO: Adicionar os demais campos quando implementar via Supabase:
      // category: _selectedCategory,
      // unit: _selectedUnit!,
      // location: _locationController.text.trim(),
      // supplier: _supplierController.text.trim(),
      // notes: _notesController.text.trim(),
      // imageUrl: imageUrl,
      // isActive: _isActive,
      // trackStock: _trackStock,
      
      // TODO: Criar movimento de estoque inicial se necessário via Supabase
      if (_trackStock && stock > 0) {
        // await supabase.from('stock_movements').insert({
        //   'product_id': productId,
        //   'type': 'in',
         //   'quantity': stock,
         //   'reason': 'Estoque inicial',
         //   'notes': 'Estoque inicial do produto',
         // });
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produto criado com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        
        Navigator.of(context).pop(true); // Retorna true para indicar sucesso
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar produto: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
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
}