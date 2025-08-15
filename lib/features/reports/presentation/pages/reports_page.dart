import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../shared/components/error_page.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  
  bool _isLoading = true;
  String? _errorMessage;
  
  // Dados dos relatórios
  Map<String, dynamic> _salesData = {};
  Map<String, dynamic> _productsData = {};
  Map<String, dynamic> _stockData = {};
  Map<String, dynamic> _financialData = {};
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadReportsData();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Relatórios'),
        actions: [
          IconButton(
            onPressed: _exportReports,
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Exportar Relatórios',
          ),
          IconButton(
            onPressed: _loadReportsData,
            icon: const Icon(Icons.refresh_outlined),
            tooltip: 'Atualizar',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.shopping_cart_outlined),
              text: 'Vendas',
            ),
            Tab(
              icon: Icon(Icons.inventory_2_outlined),
              text: 'Produtos',
            ),
            Tab(
              icon: Icon(Icons.warehouse_outlined),
              text: 'Estoque',
            ),
            Tab(
              icon: Icon(Icons.attach_money_outlined),
              text: 'Financeiro',
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? ErrorPage(
                  error: _errorMessage!,
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildSalesReport(),
                    _buildProductsReport(),
                    _buildStockReport(),
                    _buildFinancialReport(),
                  ],
                ),
    );
  }
  
  Widget _buildSalesReport() {
    return RefreshIndicator(
      onRefresh: _loadReportsData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cards de Resumo
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Total de Vendas',
                    '${_salesData['total_orders'] ?? 0}',
                    Icons.shopping_bag_outlined,
                    AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Receita Total',
                    'R\$ ${_formatCurrency(_salesData['total_revenue'] ?? 0)}',
                    Icons.attach_money_outlined,
                    AppTheme.successColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Ticket Médio',
                    'R\$ ${_formatCurrency(_salesData['average_ticket'] ?? 0)}',
                    Icons.receipt_outlined,
                    AppTheme.infoColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Vendas Hoje',
                    '${_salesData['today_orders'] ?? 0}',
                    Icons.today_outlined,
                    AppTheme.warningColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Gráfico de Vendas por Status
            _buildSectionTitle('Vendas por Status'),
            const SizedBox(height: AppSpacing.md),
            _buildSalesStatusChart(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Produtos Mais Vendidos
            _buildSectionTitle('Produtos Mais Vendidos'),
            const SizedBox(height: AppSpacing.md),
            _buildTopProductsList(_salesData['top_products'] ?? []),
          ],
        ),
      ),
    );
  }
  
  Widget _buildProductsReport() {
    return RefreshIndicator(
      onRefresh: _loadReportsData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cards de Resumo
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Total de Produtos',
                    '${_productsData['total_products'] ?? 0}',
                    Icons.inventory_2_outlined,
                    AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Produtos Ativos',
                    '${_productsData['active_products'] ?? 0}',
                    Icons.check_circle_outlined,
                    AppTheme.successColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Valor do Estoque',
                    'R\$ ${_formatCurrency(_productsData['stock_value'] ?? 0)}',
                    Icons.monetization_on_outlined,
                    AppTheme.infoColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Produtos Inativos',
                    '${_productsData['inactive_products'] ?? 0}',
                    Icons.cancel_outlined,
                    AppTheme.errorColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Gráfico de Produtos por Categoria
            _buildSectionTitle('Produtos por Categoria'),
            const SizedBox(height: AppSpacing.md),
            _buildProductsCategoryChart(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Produtos com Baixo Estoque
            _buildSectionTitle('Produtos com Baixo Estoque'),
            const SizedBox(height: AppSpacing.md),
            _buildLowStockProductsList(_productsData['low_stock_products'] ?? []),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStockReport() {
    return RefreshIndicator(
      onRefresh: _loadReportsData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cards de Resumo
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Movimentações Hoje',
                    '${_stockData['today_movements'] ?? 0}',
                    Icons.swap_horiz_outlined,
                    AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Entradas',
                    '${_stockData['total_inbound'] ?? 0}',
                    Icons.add_circle_outlined,
                    AppTheme.successColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Saídas',
                    '${_stockData['total_outbound'] ?? 0}',
                    Icons.remove_circle_outlined,
                    AppTheme.errorColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Alertas de Estoque',
                    '${_stockData['stock_alerts'] ?? 0}',
                    Icons.warning_outlined,
                    AppTheme.warningColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Gráfico de Movimentações
            _buildSectionTitle('Movimentações de Estoque'),
            const SizedBox(height: AppSpacing.md),
            _buildStockMovementsChart(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Produtos com Estoque Crítico
            _buildSectionTitle('Produtos com Estoque Crítico'),
            const SizedBox(height: AppSpacing.md),
            _buildCriticalStockList(_stockData['critical_stock'] ?? []),
          ],
        ),
      ),
    );
  }
  
  Widget _buildFinancialReport() {
    return RefreshIndicator(
      onRefresh: _loadReportsData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cards de Resumo
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Receita Bruta',
                    'R\$ ${_formatCurrency(_financialData['gross_revenue'] ?? 0)}',
                    Icons.trending_up_outlined,
                    AppTheme.successColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Custo dos Produtos',
                    'R\$ ${_formatCurrency(_financialData['cost_of_goods'] ?? 0)}',
                    Icons.trending_down_outlined,
                    AppTheme.errorColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Lucro Bruto',
                    'R\$ ${_formatCurrency(_financialData['gross_profit'] ?? 0)}',
                    Icons.attach_money_outlined,
                    AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Margem de Lucro',
                    '${_formatPercentage(_financialData['profit_margin'] ?? 0)}%',
                    Icons.percent_outlined,
                    AppTheme.infoColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Gráfico de Receita vs Custo
            _buildSectionTitle('Receita vs Custo'),
            const SizedBox(height: AppSpacing.md),
            _buildRevenueVsCostChart(),
            
            const SizedBox(height: AppSpacing.lg),
            
            // Métodos de Pagamento
            _buildSectionTitle('Métodos de Pagamento'),
            const SizedBox(height: AppSpacing.md),
            _buildPaymentMethodsChart(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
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
                  icon,
                  color: color,
                  size: 24,
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Icon(
                    Icons.trending_up,
                    color: color,
                    size: 16,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppSpacing.sm),
            
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            
            const SizedBox(height: AppSpacing.xs),
            
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );
  }
  
  Widget _buildSalesStatusChart() {
    final statusData = _salesData['status_distribution'] as Map<String, dynamic>? ?? {};
    
    if (statusData.isEmpty) {
      return _buildEmptyChart('Nenhum dado de vendas disponível');
    }
    
    return Container(
      height: 200,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: PieChart(
        PieChartData(
          sections: statusData.entries.map((entry) {
            return PieChartSectionData(
              value: entry.value.toDouble(),
              title: '${entry.value}',
              color: _getStatusColor(entry.key),
              radius: 60,
            );
          }).toList(),
        ),
      ),
    );
  }
  
  Widget _buildProductsCategoryChart() {
    final categoryData = _productsData['category_distribution'] as Map<String, dynamic>? ?? {};
    
    if (categoryData.isEmpty) {
      return _buildEmptyChart('Nenhum dado de categoria disponível');
    }
    
    return Container(
      height: 200,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          barGroups: categoryData.entries.map((entry) {
            return BarChartGroupData(
              x: categoryData.keys.toList().indexOf(entry.key),
              barRods: [
                BarChartRodData(
                  toY: entry.value.toDouble(),
                  color: AppTheme.primaryColor,
                  width: 20,
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
  
  Widget _buildStockMovementsChart() {
    final movementsData = _stockData['movements_timeline'] as List<dynamic>? ?? [];
    
    if (movementsData.isEmpty) {
      return _buildEmptyChart('Nenhum dado de movimentação disponível');
    }
    
    return Container(
      height: 200,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: movementsData.asMap().entries.map((entry) {
                return FlSpot(
                  entry.key.toDouble(),
                  entry.value['count'].toDouble(),
                );
              }).toList(),
              isCurved: true,
              color: AppTheme.primaryColor,
              barWidth: 3,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRevenueVsCostChart() {
    final revenueData = _financialData['revenue_timeline'] as List<dynamic>? ?? [];
    final costData = _financialData['cost_timeline'] as List<dynamic>? ?? [];
    
    if (revenueData.isEmpty && costData.isEmpty) {
      return _buildEmptyChart('Nenhum dado financeiro disponível');
    }
    
    return Container(
      height: 200,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: LineChart(
        LineChartData(
          lineBarsData: [
            if (revenueData.isNotEmpty)
              LineChartBarData(
                spots: revenueData.asMap().entries.map((entry) {
                  return FlSpot(
                    entry.key.toDouble(),
                    entry.value['amount'].toDouble(),
                  );
                }).toList(),
                isCurved: true,
                color: AppTheme.successColor,
                barWidth: 3,
              ),
            if (costData.isNotEmpty)
              LineChartBarData(
                spots: costData.asMap().entries.map((entry) {
                  return FlSpot(
                    entry.key.toDouble(),
                    entry.value['amount'].toDouble(),
                  );
                }).toList(),
                isCurved: true,
                color: AppTheme.errorColor,
                barWidth: 3,
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildPaymentMethodsChart() {
    final paymentData = _financialData['payment_methods'] as Map<String, dynamic>? ?? {};
    
    if (paymentData.isEmpty) {
      return _buildEmptyChart('Nenhum dado de pagamento disponível');
    }
    
    return Container(
      height: 200,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: PieChart(
        PieChartData(
          sections: paymentData.entries.map((entry) {
            return PieChartSectionData(
              value: entry.value.toDouble(),
              title: entry.key,
              color: _getPaymentMethodColor(entry.key),
              radius: 60,
            );
          }).toList(),
        ),
      ),
    );
  }
  
  Widget _buildEmptyChart(String message) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bar_chart_outlined,
              size: 48,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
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
  
  Widget _buildTopProductsList(List<dynamic> products) {
    if (products.isEmpty) {
      return _buildEmptyList('Nenhum produto vendido ainda');
    }
    
    return Column(
      children: products.take(5).map((product) {
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
              child: Text(
                '${products.indexOf(product) + 1}',
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(product['name'] ?? ''),
            subtitle: Text('${product['quantity_sold']} vendidos'),
            trailing: Text(
              'R\$ ${_formatCurrency(product['total_revenue'] ?? 0)}',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.successColor,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
  
  Widget _buildLowStockProductsList(List<dynamic> products) {
    if (products.isEmpty) {
      return _buildEmptyList('Nenhum produto com baixo estoque');
    }
    
    return Column(
      children: products.take(5).map((product) {
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: ListTile(
            leading: Icon(
              Icons.warning_outlined,
              color: AppTheme.warningColor,
            ),
            title: Text(product['name'] ?? ''),
            subtitle: Text('Estoque: ${product['stock']} / Mín: ${product['min_stock']}'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppTheme.warningColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Text(
                'Baixo',
                style: TextStyle(
                  color: AppTheme.warningColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
  
  Widget _buildCriticalStockList(List<dynamic> products) {
    if (products.isEmpty) {
      return _buildEmptyList('Nenhum produto com estoque crítico');
    }
    
    return Column(
      children: products.take(5).map((product) {
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: ListTile(
            leading: Icon(
              Icons.error_outline,
              color: AppTheme.errorColor,
            ),
            title: Text(product['name'] ?? ''),
            subtitle: Text('Estoque: ${product['stock']} / Mín: ${product['min_stock']}'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Text(
                'Crítico',
                style: TextStyle(
                  color: AppTheme.errorColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
  
  Widget _buildEmptyList(String message) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.list_outlined,
              size: 48,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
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
  
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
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
  
  Color _getPaymentMethodColor(String method) {
    switch (method.toLowerCase()) {
      case 'credit_card':
        return AppTheme.primaryColor;
      case 'debit_card':
        return AppTheme.infoColor;
      case 'pix':
        return AppTheme.successColor;
      case 'cash':
        return AppTheme.warningColor;
      case 'bank_transfer':
        return AppTheme.errorColor;
      default:
        return AppTheme.textSecondary;
    }
  }
  
  String _formatCurrency(dynamic value) {
    if (value == null) return '0,00';
    final number = double.tryParse(value.toString()) ?? 0.0;
    return number.toStringAsFixed(2).replaceAll('.', ',');
  }
  
  String _formatPercentage(dynamic value) {
    if (value == null) return '0,0';
    final number = double.tryParse(value.toString()) ?? 0.0;
    return number.toStringAsFixed(1).replaceAll('.', ',');
  }
  
  Future<void> _loadReportsData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      final database = ref.read(appDatabaseProvider);
      
      // Carregar dados de vendas
      final salesData = await _loadSalesData(database);
      
      // Carregar dados de produtos
      final productsData = await _loadProductsData(database);
      
      // Carregar dados de estoque
      final stockData = await _loadStockData(database);
      
      // Carregar dados financeiros
      final financialData = await _loadFinancialData(database);
      
      setState(() {
        _salesData = salesData;
        _productsData = productsData;
        _stockData = stockData;
        _financialData = financialData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = ExceptionHandler.getDisplayMessage(e as Exception);
        _isLoading = false;
      });
    }
  }
  
  Future<Map<String, dynamic>> _loadSalesData(AppDatabase database) async {
    // Implementar carregamento de dados de vendas
    // Por enquanto, retornando dados mock
    return {
      'total_orders': 150,
      'total_revenue': 45000.00,
      'average_ticket': 300.00,
      'today_orders': 12,
      'status_distribution': {
        'pending': 25,
        'processing': 40,
        'shipped': 35,
        'delivered': 45,
        'cancelled': 5,
      },
      'top_products': [
        {'name': 'Produto A', 'quantity_sold': 50, 'total_revenue': 15000.00},
        {'name': 'Produto B', 'quantity_sold': 35, 'total_revenue': 10500.00},
        {'name': 'Produto C', 'quantity_sold': 28, 'total_revenue': 8400.00},
      ],
    };
  }
  
  Future<Map<String, dynamic>> _loadProductsData(AppDatabase database) async {
    // Implementar carregamento de dados de produtos
    // Por enquanto, retornando dados mock
    return {
      'total_products': 250,
      'active_products': 230,
      'inactive_products': 20,
      'stock_value': 125000.00,
      'category_distribution': {
        'Eletrônicos': 50,
        'Roupas': 80,
        'Casa': 45,
        'Esportes': 35,
        'Livros': 40,
      },
      'low_stock_products': [
        {'name': 'Produto X', 'stock': 5, 'min_stock': 10},
        {'name': 'Produto Y', 'stock': 3, 'min_stock': 8},
        {'name': 'Produto Z', 'stock': 7, 'min_stock': 15},
      ],
    };
  }
  
  Future<Map<String, dynamic>> _loadStockData(AppDatabase database) async {
    // Implementar carregamento de dados de estoque
    // Por enquanto, retornando dados mock
    return {
      'today_movements': 25,
      'total_inbound': 150,
      'total_outbound': 120,
      'stock_alerts': 8,
      'movements_timeline': [
        {'date': '2024-01-01', 'count': 10},
        {'date': '2024-01-02', 'count': 15},
        {'date': '2024-01-03', 'count': 8},
        {'date': '2024-01-04', 'count': 20},
        {'date': '2024-01-05', 'count': 12},
      ],
      'critical_stock': [
        {'name': 'Produto Critical 1', 'stock': 0, 'min_stock': 5},
        {'name': 'Produto Critical 2', 'stock': 1, 'min_stock': 10},
      ],
    };
  }
  
  Future<Map<String, dynamic>> _loadFinancialData(AppDatabase database) async {
    // Implementar carregamento de dados financeiros
    // Por enquanto, retornando dados mock
    return {
      'gross_revenue': 45000.00,
      'cost_of_goods': 27000.00,
      'gross_profit': 18000.00,
      'profit_margin': 40.0,
      'revenue_timeline': [
        {'date': '2024-01-01', 'amount': 5000.00},
        {'date': '2024-01-02', 'amount': 7500.00},
        {'date': '2024-01-03', 'amount': 6200.00},
        {'date': '2024-01-04', 'amount': 8900.00},
        {'date': '2024-01-05', 'amount': 7400.00},
      ],
      'cost_timeline': [
        {'date': '2024-01-01', 'amount': 3000.00},
        {'date': '2024-01-02', 'amount': 4500.00},
        {'date': '2024-01-03', 'amount': 3720.00},
        {'date': '2024-01-04', 'amount': 5340.00},
        {'date': '2024-01-05', 'amount': 4440.00},
      ],
      'payment_methods': {
        'Cartão de Crédito': 45,
        'PIX': 30,
        'Cartão de Débito': 15,
        'Dinheiro': 8,
        'Transferência': 2,
      },
    };
  }
  
  void _exportReports() {
    // Implementar exportação de relatórios
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Funcionalidade de exportação será implementada em breve'),
      ),
    );
  }
}