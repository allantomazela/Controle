import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/database.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../shared/components/error_page.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  bool _isLoading = true;
  Map<String, int> _dashboardCounts = {};
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? InlineErrorWidget(
                  customMessage: _errorMessage,
                  onRetry: _loadDashboardData,
                )
              : RefreshIndicator(
                  onRefresh: _loadDashboardData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header com saudação
                        _buildHeader(),
                        
                        const SizedBox(height: AppSpacing.lg),
                        
                        // Cards de resumo
                        _buildSummaryCards(),
                        
                        const SizedBox(height: AppSpacing.lg),
                        
                        // Ações rápidas
                        _buildQuickActions(),
                        
                        const SizedBox(height: AppSpacing.lg),
                        
                        // Alertas recentes
                        _buildRecentAlerts(),
                        
                        const SizedBox(height: AppSpacing.lg),
                        
                        // Estatísticas
                        _buildStatistics(),
                      ],
                    ),
                  ),
                ),
    );
  }
  
  Widget _buildHeader() {
    final hour = DateTime.now().hour;
    String greeting;
    
    if (hour < 12) {
      greeting = 'Bom dia';
    } else if (hour < 18) {
      greeting = 'Boa tarde';
    } else {
      greeting = 'Boa noite';
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Aqui está um resumo do seu negócio',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
  
  Widget _buildSummaryCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Resumo Geral',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        
        // Grid de cards
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: 1.5,
          children: [
            _buildSummaryCard(
              title: 'Produtos',
              value: _dashboardCounts['products']?.toString() ?? '0',
              icon: Icons.inventory_2_outlined,
              color: AppTheme.primaryColor,
              onTap: () => context.push(AppRoutes.inventory),
            ),
            _buildSummaryCard(
              title: 'Pedidos',
              value: _dashboardCounts['orders']?.toString() ?? '0',
              icon: Icons.shopping_cart_outlined,
              color: AppTheme.secondaryColor,
              onTap: () => context.push(AppRoutes.sales),
            ),
            _buildSummaryCard(
              title: 'Alertas',
              value: _dashboardCounts['alerts']?.toString() ?? '0',
              icon: Icons.warning_outlined,
              color: AppTheme.warningColor,
              onTap: () => context.push(AppRoutes.alerts),
            ),
            _buildSummaryCard(
              title: 'Movimentações',
              value: _dashboardCounts['movements']?.toString() ?? '0',
              icon: Icons.swap_horiz_outlined,
              color: AppTheme.infoColor,
              onTap: () => context.push('${AppRoutes.inventory}/movements'),
            ),
          ],
        ),
      ],
    );
  }
  
  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: AppElevation.sm,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      size: 24,
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: AppTheme.textHint,
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ações Rápidas',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        
        Row(
          children: [
            Expanded(
              child: _buildQuickActionButton(
                title: 'Novo Produto',
                icon: Icons.add_box_outlined,
                color: AppTheme.primaryColor,
                onTap: () => context.push('${AppRoutes.inventory}/add'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _buildQuickActionButton(
                title: 'Nova Venda',
                icon: Icons.point_of_sale_outlined,
                color: AppTheme.successColor,
                onTap: () => context.push('${AppRoutes.sales}/add'),
              ),
            ),
          ],
        ),
      ],
    );
  }
  
  Widget _buildQuickActionButton({
    required String title,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: AppElevation.sm,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 32,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildRecentAlerts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Alertas Recentes',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton(
              onPressed: () => context.push(AppRoutes.alerts),
              child: const Text('Ver todos'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        
        // Lista de alertas (placeholder)
        Card(
          elevation: AppElevation.sm,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                _buildAlertItem(
                  title: 'Estoque baixo',
                  subtitle: 'Produto XYZ com apenas 5 unidades',
                  icon: Icons.warning_outlined,
                  color: AppTheme.warningColor,
                ),
                const Divider(),
                _buildAlertItem(
                  title: 'Pedido pendente',
                  subtitle: 'Pedido #001 aguardando processamento',
                  icon: Icons.pending_outlined,
                  color: AppTheme.infoColor,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildAlertItem({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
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
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: AppTheme.textHint,
      ),
    );
  }
  
  Widget _buildStatistics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Estatísticas',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        
        Card(
          elevation: AppElevation.sm,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                _buildStatisticRow(
                  label: 'Produtos ativos',
                  value: _dashboardCounts['activeProducts']?.toString() ?? '0',
                  color: AppTheme.successColor,
                ),
                const SizedBox(height: AppSpacing.sm),
                _buildStatisticRow(
                  label: 'Produtos com estoque baixo',
                  value: _dashboardCounts['lowStockProducts']?.toString() ?? '0',
                  color: AppTheme.warningColor,
                ),
                const SizedBox(height: AppSpacing.sm),
                _buildStatisticRow(
                  label: 'Pedidos pendentes',
                  value: _dashboardCounts['pendingOrders']?.toString() ?? '0',
                  color: AppTheme.infoColor,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildStatisticRow({
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
  
  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // TODO: Implementar contadores do dashboard via Supabase
      // final counts = await supabase.rpc('get_dashboard_counts');
      final counts = {
        'total_products': 0,
        'total_orders': 0,
        'total_alerts': 0,
        'low_stock_products': 0
      };
      
      setState(() {
        _dashboardCounts = counts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar dados do dashboard: ${e.toString()}';
        _isLoading = false;
      });
    }
  }
}