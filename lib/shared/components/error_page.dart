import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';

class ErrorPage extends StatelessWidget {
  final String? error;
  final VoidCallback? onRetry;
  final String? customMessage;
  
  const ErrorPage({
    super.key,
    this.error,
    this.onRetry,
    this.customMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Erro'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Ícone de erro
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(60),
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 64,
                  color: AppTheme.errorColor,
                ),
              ),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Título do erro
              Text(
                'Oops! Algo deu errado',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: AppSpacing.md),
              
              // Mensagem do erro
              Text(
                customMessage ?? _getErrorMessage(error),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppTheme.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Botões de ação
              Column(
                children: [
                  // Botão de tentar novamente
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: onRetry ?? () => _defaultRetry(context),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Tentar Novamente'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: AppSpacing.md),
                  
                  // Botão para voltar ao início
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => context.go('/dashboard'),
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Voltar ao Início'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Informações técnicas (apenas em modo debug)
              if (error != null && _isDebugMode()) ...
                [
                  ExpansionTile(
                    title: const Text(
                      'Detalhes Técnicos',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Text(
                          error!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontFamily: 'monospace',
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
            ],
          ),
        ),
      ),
    );
  }
  
  String _getErrorMessage(String? error) {
    if (error == null) {
      return 'Ocorreu um erro inesperado. Tente novamente em alguns instantes.';
    }
    
    // Mapear erros comuns para mensagens amigáveis
    if (error.toLowerCase().contains('network') || 
        error.toLowerCase().contains('connection')) {
      return 'Problema de conexão com a internet. Verifique sua conexão e tente novamente.';
    }
    
    if (error.toLowerCase().contains('timeout')) {
      return 'A operação demorou mais que o esperado. Tente novamente.';
    }
    
    if (error.toLowerCase().contains('unauthorized') ||
        error.toLowerCase().contains('authentication')) {
      return 'Sessão expirada. Faça login novamente.';
    }
    
    if (error.toLowerCase().contains('not found') ||
        error.toLowerCase().contains('404')) {
      return 'A página ou recurso solicitado não foi encontrado.';
    }
    
    if (error.toLowerCase().contains('server') ||
        error.toLowerCase().contains('500')) {
      return 'Problema no servidor. Tente novamente em alguns instantes.';
    }
    
    // Mensagem genérica para outros erros
    return 'Ocorreu um erro inesperado. Tente novamente em alguns instantes.';
  }
  
  void _defaultRetry(BuildContext context) {
    // Tenta recarregar a página atual ou volta para o dashboard
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/dashboard');
    }
  }
  
  bool _isDebugMode() {
    bool inDebugMode = false;
    assert(inDebugMode = true);
    return inDebugMode;
  }
}

// Widget para exibir erros inline em outras páginas
class InlineErrorWidget extends StatelessWidget {
  final String? error;
  final VoidCallback? onRetry;
  final String? customMessage;
  final bool compact;
  
  const InlineErrorWidget({
    super.key,
    this.error,
    this.onRetry,
    this.customMessage,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
      margin: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.05),
        border: Border.all(
          color: AppTheme.errorColor.withValues(alpha: 0.2),
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: compact ? 32 : 48,
            color: AppTheme.errorColor,
          ),
          
          SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
          
          Text(
            customMessage ?? 'Erro ao carregar dados',
            style: TextStyle(
              fontSize: compact ? 14 : 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.errorColor,
            ),
            textAlign: TextAlign.center,
          ),
          
          if (onRetry != null) ...
            [
              SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
              
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tentar Novamente'),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.errorColor,
                ),
              ),
            ],
        ],
      ),
    );
  }
}

// Widget para estado vazio
class EmptyStateWidget extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  
  const EmptyStateWidget({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 80,
              color: AppTheme.textHint,
            ),
            
            const SizedBox(height: AppSpacing.lg),
            
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: AppSpacing.sm),
            
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textHint,
              ),
              textAlign: TextAlign.center,
            ),
            
            if (actionLabel != null && onAction != null) ...
              [
                const SizedBox(height: AppSpacing.lg),
                
                ElevatedButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
          ],
        ),
      ),
    );
  }
}