import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../shared/components/error_page.dart';

class AlertsPage extends ConsumerStatefulWidget {
  const AlertsPage({super.key});

  @override
  ConsumerState<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends ConsumerState<AlertsPage> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _alerts = [];
  List<Map<String, dynamic>> _filteredAlerts = [];
  
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'all';
  String _selectedSeverity = 'all';
  String _selectedType = 'all';
  String _sortBy = 'created';
  bool _sortAscending = false;
  
  @override
  void initState() {
    super.initState();
    _loadAlerts();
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
      appBar: AppBar(
        title: const Text('Alertas'),
        actions: [
          IconButton(
            onPressed: _markAllAsRead,
            icon: const Icon(Icons.mark_email_read_outlined),
            tooltip: 'Marcar todos como lidos',
          ),
          PopupMenuButton<String>(
            onSelected: _onMenuSelected,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'mark_all_read',
                child: ListTile(
                  leading: Icon(Icons.mark_email_read_outlined),
                  title: Text('Marcar todos como lidos'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'delete_read',
                child: ListTile(
                  leading: Icon(Icons.delete_sweep_outlined),
                  title: Text('Excluir lidos'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'delete_all',
                child: ListTile(
                  leading: Icon(Icons.delete_outlined, color: Colors.red),
                  title: Text('Excluir todos', style: TextStyle(color: Colors.red)),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Barra de pesquisa e filtros
          _buildSearchAndFilters(),
          
          // Lista de alertas
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? InlineErrorWidget(
                        customMessage: _errorMessage,
                        onRetry: _loadAlerts,
                      )
                    : _buildAlertsList(),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      color: AppTheme.surfaceColor,
      child: Column(
        children: [
          // Barra de pesquisa
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Pesquisar alertas...',
              prefixIcon: const Icon(Icons.search_outlined),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: _clearSearch,
                      icon: const Icon(Icons.clear),
                    )
                  : null,
            ),
            onChanged: _onSearchChanged,
          ),
          
          const SizedBox(height: AppSpacing.md),
          
          // Filtros
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Filtro por status
                _buildFilterChip(
                  'Todos',
                  _selectedFilter == 'all',
                  () => _setFilter('all'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _buildFilterChip(
                  'Não lidos',
                  _selectedFilter == 'unread',
                  () => _setFilter('unread'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _buildFilterChip(
                  'Lidos',
                  _selectedFilter == 'read',
                  () => _setFilter('read'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _buildFilterChip(
                  'Acionáveis',
                  _selectedFilter == 'actionable',
                  () => _setFilter('actionable'),
                ),
                
                const SizedBox(width: AppSpacing.lg),
                
                // Filtro por severidade
                _buildFilterChip(
                  'Críticos',
                  _selectedSeverity == 'critical',
                  () => _setSeverityFilter('critical'),
                  color: Colors.red.shade800,
                ),
                const SizedBox(width: AppSpacing.sm),
                _buildFilterChip(
                  'Altos',
                  _selectedSeverity == 'high',
                  () => _setSeverityFilter('high'),
                  color: AppTheme.errorColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                _buildFilterChip(
                  'Médios',
                  _selectedSeverity == 'medium',
                  () => _setSeverityFilter('medium'),
                  color: AppTheme.warningColor,
                ),
                
                const SizedBox(width: AppSpacing.lg),
                
                // Botão de ordenação
                _buildSortButton(),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildFilterChip(
    String label,
    bool isSelected,
    VoidCallback onTap, {
    Color? color,
  }) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
      selectedColor: (color ?? AppTheme.primaryColor).withOpacity(0.2),
      checkmarkColor: color ?? AppTheme.primaryColor,
      labelStyle: TextStyle(
        color: isSelected ? (color ?? AppTheme.primaryColor) : null,
        fontWeight: isSelected ? FontWeight.w600 : null,
      ),
    );
  }
  
  Widget _buildSortButton() {
    return PopupMenuButton<String>(
      onSelected: _setSortBy,
      child: Chip(
        avatar: Icon(
          _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
          size: 16,
        ),
        label: Text(_getSortLabel()),
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'created',
          child: Text('Data de criação'),
        ),
        const PopupMenuItem(
          value: 'severity',
          child: Text('Severidade'),
        ),
        const PopupMenuItem(
          value: 'type',
          child: Text('Tipo'),
        ),
        const PopupMenuItem(
          value: 'title',
          child: Text('Título'),
        ),
      ],
    );
  }
  
  Widget _buildAlertsList() {
    if (_filteredAlerts.isEmpty) {
      return const EmptyStateWidget(
        title: 'Nenhum alerta encontrado',
        message: 'Não há alertas que correspondam aos filtros selecionados',
        icon: Icons.notifications_none_outlined,
      );
    }
    
    return RefreshIndicator(
      onRefresh: _loadAlerts,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _filteredAlerts.length,
        itemBuilder: (context, index) {
          final alert = _filteredAlerts[index];
          return _buildAlertCard(alert);
        },
      ),
    );
  }
  
  Widget _buildAlertCard(Map<String, dynamic> alert) {
    return Card(
      elevation: AppElevation.sm,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        onTap: () => _viewAlertDetails(alert['id']),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: _getSeverityColor(alert['severity']).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(
                      _getAlertIcon(alert['type']),
            color: _getSeverityColor(alert['severity']),
                      size: 20,
                    ),
                  ),
                  
                  const SizedBox(width: AppSpacing.md),
                  
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (!(alert['is_read'] ?? false))
                              Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(right: AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            
                            Expanded(
                              child: Text(
                                alert['title'] ?? '',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: (alert['is_read'] ?? false) ? FontWeight.w500 : FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: AppSpacing.xs),
                        
                        Text(
                          alert['message'] ?? '',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        DateFormat('dd/MM HH:mm').format(DateTime.parse(alert['created_at'] ?? DateTime.now().toIso8601String())),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      
                      const SizedBox(height: AppSpacing.xs),
                      
                      if (alert['is_actionable'] ?? false)
                        Icon(
                          Icons.play_arrow_outlined,
                          size: 16,
                          color: AppTheme.primaryColor,
                        ),
                    ],
                  ),
                ],
              ),
              
              const SizedBox(height: AppSpacing.md),
              
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: _getSeverityColor(alert['severity'] ?? '').withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      _getSeverityLabel(alert['severity'] ?? ''),
                      style: TextStyle(
                        color: _getSeverityColor(alert['severity'] ?? ''),
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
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
                      color: _getTypeColor(alert['type'] ?? '').withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      _getTypeLabel(alert['type'] ?? ''),
                      style: TextStyle(
                        color: _getTypeColor(alert['type'] ?? ''),
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  
                  const Spacer(),
                  
                  // Ações rápidas
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _toggleReadStatus(alert),
                        icon: Icon(
                          (alert['is_read'] ?? false)
                              ? Icons.mark_email_unread_outlined
                              : Icons.mark_email_read_outlined,
                          size: 20,
                        ),
                        tooltip: (alert['is_read'] ?? false) ? 'Marcar como não lido' : 'Marcar como lido',
                      ),
                      
                      if (alert['is_actionable'] ?? false)
                        IconButton(
                          onPressed: () => _takeAction(alert),
                          icon: const Icon(
                            Icons.play_arrow_outlined,
                            size: 20,
                          ),
                          tooltip: 'Executar ação',
                        ),
                      
                      IconButton(
                        onPressed: () => _deleteAlert(alert),
                        icon: const Icon(
                          Icons.delete_outlined,
                          size: 20,
                        ),
                        tooltip: 'Excluir alerta',
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Color _getSeverityColor(String severity) {
    switch (severity) {
      case 'low':
        return AppTheme.infoColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'high':
        return AppTheme.errorColor;
      case 'critical':
        return Colors.red.shade800;
      default:
        return AppTheme.textSecondary;
    }
  }
  
  Color _getTypeColor(String type) {
    switch (type) {
      case 'stock':
        return AppTheme.warningColor;
      case 'order':
        return AppTheme.infoColor;
      case 'system':
        return AppTheme.errorColor;
      case 'security':
        return Colors.red.shade800;
      default:
        return AppTheme.primaryColor;
    }
  }
  
  String _getSeverityLabel(String severity) {
    switch (severity) {
      case 'low':
        return 'Baixa';
      case 'medium':
        return 'Média';
      case 'high':
        return 'Alta';
      case 'critical':
        return 'Crítica';
      default:
        return severity;
    }
  }
  
  String _getTypeLabel(String type) {
    switch (type) {
      case 'stock':
        return 'Estoque';
      case 'order':
        return 'Pedido';
      case 'system':
        return 'Sistema';
      case 'security':
        return 'Segurança';
      default:
        return type;
    }
  }
  
  String _getSortLabel() {
    switch (_sortBy) {
      case 'created':
        return 'Data';
      case 'severity':
        return 'Severidade';
      case 'type':
        return 'Tipo';
      case 'title':
        return 'Título';
      default:
        return 'Ordenar';
    }
  }
  
  IconData _getAlertIcon(String type) {
    switch (type) {
      case 'stock':
        return Icons.inventory_outlined;
      case 'order':
        return Icons.receipt_outlined;
      case 'system':
        return Icons.error_outline;
      case 'security':
        return Icons.security_outlined;
      default:
        return Icons.notification_important_outlined;
    }
  }
  
  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
    _applyFilters();
  }
  
  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
    _applyFilters();
  }
  
  void _setFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
      if (filter != 'all') {
        _selectedSeverity = 'all';
        _selectedType = 'all';
      }
    });
    _applyFilters();
  }
  
  void _setSeverityFilter(String severity) {
    setState(() {
      _selectedSeverity = _selectedSeverity == severity ? 'all' : severity;
      if (_selectedSeverity != 'all') {
        _selectedFilter = 'all';
        _selectedType = 'all';
      }
    });
    _applyFilters();
  }
  
  void _setTypeFilter(String type) {
    setState(() {
      _selectedType = _selectedType == type ? 'all' : type;
      if (_selectedType != 'all') {
        _selectedFilter = 'all';
        _selectedSeverity = 'all';
      }
    });
    _applyFilters();
  }
  
  void _setSortBy(String sortBy) {
    setState(() {
      if (_sortBy == sortBy) {
        _sortAscending = !_sortAscending;
      } else {
        _sortBy = sortBy;
        _sortAscending = false;
      }
    });
    _applyFilters();
  }
  
  void _applyFilters() {
    List<Map<String, dynamic>> filtered = List.from(_alerts);
    
    // Aplicar filtro de pesquisa
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((alert) {
        return (alert['title'] ?? '').toLowerCase().contains(_searchQuery.toLowerCase()) ||
            (alert['message'] ?? '').toLowerCase().contains(_searchQuery.toLowerCase()) ||
            (alert['type'] ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }
    
    // Aplicar filtro de status
    switch (_selectedFilter) {
      case 'unread':
        filtered = filtered.where((alert) => !(alert['is_read'] ?? false)).toList();
        break;
      case 'read':
        filtered = filtered.where((alert) => alert['is_read'] ?? false).toList();
        break;
      case 'actionable':
        filtered = filtered.where((alert) => alert['is_actionable'] ?? false).toList();
        break;
    }
    
    // Aplicar filtro de severidade
    if (_selectedSeverity != 'all') {
      filtered = filtered.where((alert) => alert['severity'] == _selectedSeverity).toList();
    }
    
    // Aplicar filtro de tipo
    if (_selectedType != 'all') {
      filtered = filtered.where((alert) => alert['type'] == _selectedType).toList();
    }
    
    // Aplicar ordenação
    filtered.sort((a, b) {
      int comparison;
      switch (_sortBy) {
        case 'severity':
          final severityOrder = ['low', 'medium', 'high', 'critical'];
          comparison = severityOrder.indexOf(a['severity'] ?? '').compareTo(severityOrder.indexOf(b['severity'] ?? ''));
          break;
        case 'type':
          comparison = (a['type'] ?? '').compareTo(b['type'] ?? '');
          break;
        case 'title':
          comparison = (a['title'] ?? '').compareTo(b['title'] ?? '');
          break;
        case 'created':
        default:
          comparison = DateTime.parse(a['created_at'] ?? DateTime.now().toIso8601String()).compareTo(DateTime.parse(b['created_at'] ?? DateTime.now().toIso8601String()));
          break;
      }
      return _sortAscending ? comparison : -comparison;
    });
    
    setState(() {
      _filteredAlerts = filtered;
    });
  }
  
  void _onMenuSelected(String value) {
    switch (value) {
      case 'mark_all_read':
        _markAllAsRead();
        break;
      case 'delete_read':
        _deleteReadAlerts();
        break;
      case 'delete_all':
        _deleteAllAlerts();
        break;
    }
  }
  
  void _viewAlertDetails(String alertId) {
    context.push('${AppRoutes.alerts}/$alertId');
  }
  
  void _toggleReadStatus(Map<String, dynamic> alert) async {
    try {
      final updatedAlert = Map<String, dynamic>.from(alert);
      updatedAlert['is_read'] = !(alert['is_read'] ?? false);
      updatedAlert['updated_at'] = DateTime.now().toIso8601String();
      
      // TODO: Implementar atualização de alerta via Supabase
      // await supabase.from('alerts').update(updatedAlert).eq('id', alertId);
      await _loadAlerts();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao atualizar status: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  void _takeAction(Map<String, dynamic> alert) {
    // TODO: Implementar execução de ações específicas
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Execução de ações será implementada'),
      ),
    );
  }
  
  void _deleteAlert(Map<String, dynamic> alert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Alerta'),
        content: Text('Tem certeza que deseja excluir o alerta "${alert['title'] ?? ''}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _performDeleteAlert(alert['id']);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _performDeleteAlert(String alertId) async {
    try {
      // TODO: Implementar exclusão de alerta via Supabase
      // await supabase.from('alerts').delete().eq('id', alertId);
      await _loadAlerts();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alerta excluído com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao excluir alerta: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  void _markAllAsRead() async {
    try {
      // TODO: Implementar marcação de todos os alertas como lidos via Supabase
      // await supabase.from('alerts').update({'is_read': true}).neq('is_read', true);
      await _loadAlerts();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Todos os alertas foram marcados como lidos'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao marcar alertas como lidos: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  void _deleteReadAlerts() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Alertas Lidos'),
        content: const Text(
          'Tem certeza que deseja excluir todos os alertas marcados como lidos? Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _performDeleteReadAlerts();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _performDeleteReadAlerts() async {
    try {
      // TODO: Implementar exclusão de alertas lidos via Supabase
      // await supabase.from('alerts').delete().eq('is_read', true);
      await _loadAlerts();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alertas lidos excluídos com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao excluir alertas: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  void _deleteAllAlerts() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Todos os Alertas'),
        content: const Text(
          'Tem certeza que deseja excluir TODOS os alertas? Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _performDeleteAllAlerts();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Excluir Todos'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _performDeleteAllAlerts() async {
    try {
      // TODO: Implementar exclusão de todos os alertas via Supabase
      // await supabase.from('alerts').delete();
      await _loadAlerts();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Todos os alertas foram excluídos'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao excluir alertas: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  Future<void> _loadAlerts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // TODO: Implementar busca de todos os alertas via Supabase
    // final alerts = await supabase.from('alerts').select().order('created_at', ascending: false);
    final alerts = <Map<String, dynamic>>[];
      
      setState(() {
        _alerts = alerts.cast<Map<String, dynamic>>();
        _isLoading = false;
      });
      
      _applyFilters();
    } catch (e) {
      setState(() {
        _errorMessage = 'Erro ao carregar alertas: ${ExceptionHandler.getDisplayMessage(e as Exception)}';
        _isLoading = false;
      });
    }
  }
}