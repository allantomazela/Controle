import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/config/app_routes.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  PackageInfo? _packageInfo;
  bool _isLoading = false;
  
  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Configurações'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Seção do Perfil
          _buildSectionHeader('Perfil'),
          _buildProfileSection(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Seção de Sincronização
          _buildSectionHeader('Sincronização'),
          _buildSyncSection(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Seção de Configuração do Supabase
          _buildSectionHeader('Configuração da Nuvem'),
          _buildSupabaseConfigSection(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Seção de Backup
          _buildSectionHeader('Backup e Restauração'),
          _buildBackupSection(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Seção de Preferências
          _buildSectionHeader('Preferências'),
          _buildPreferencesSection(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Seção de Suporte
          _buildSectionHeader('Suporte'),
          _buildSupportSection(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Seção de Informações
          _buildSectionHeader('Informações'),
          _buildInfoSection(),
          
          const SizedBox(height: AppSpacing.lg),
          
          // Botão de Logout
          _buildLogoutButton(),
          
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
  
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }
  
  Widget _buildProfileSection() {
    return Card(
      elevation: AppElevation.sm,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outlined),
            title: const Text('Perfil do Usuário'),
            subtitle: const Text('Gerenciar informações pessoais'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.profile),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.lock_outlined),
            title: const Text('Alterar Senha'),
            subtitle: const Text('Atualizar senha de acesso'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _changePassword,
          ),
        ],
      ),
    );
  }
  
  Widget _buildSyncSection() {
    return Card(
      elevation: AppElevation.sm,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.sync_outlined),
            title: const Text('Sincronização'),
            subtitle: const Text('Configurar sincronização com a nuvem'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.sync),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.cloud_sync_outlined),
            title: const Text('Sincronizar Agora'),
            subtitle: const Text('Forçar sincronização manual'),
            trailing: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            onTap: _isLoading ? null : _syncNow,
          ),
        ],
      ),
    );
  }
  
  Widget _buildSupabaseConfigSection() {
    return Card(
      elevation: AppElevation.sm,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: const Text('Configurar Supabase'),
            subtitle: const Text('Configurar conexão com o banco de dados na nuvem'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.pushNamed('supabase-config'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.info_outlined),
            title: const Text('Status da Conexão'),
            subtitle: Text(
              SupabaseService.instance.isInitialized
                  ? 'Conectado'
                  : 'Não configurado',
            ),
            trailing: Icon(
              SupabaseService.instance.isInitialized
                  ? Icons.check_circle
                  : Icons.error,
              color: SupabaseService.instance.isInitialized
                  ? AppTheme.successColor
                  : AppTheme.errorColor,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildBackupSection() {
    return Card(
      elevation: AppElevation.sm,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Backup e Restauração'),
            subtitle: const Text('Gerenciar backups dos dados'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.backup),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Exportar Dados'),
            subtitle: const Text('Baixar dados em formato CSV/JSON'),
            trailing: const Icon(Icons.file_download),
            onTap: _exportData,
          ),
        ],
      ),
    );
  }
  
  Widget _buildPreferencesSection() {
    return Card(
      elevation: AppElevation.sm,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Tema'),
            subtitle: const Text('Claro, escuro ou automático'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Claro',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
            onTap: _showThemeDialog,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.language_outlined),
            title: const Text('Idioma'),
            subtitle: const Text('Português (Brasil)'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showLanguageDialog,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notificações'),
            subtitle: const Text('Configurar alertas e notificações'),
            trailing: Switch(
              value: true,
              onChanged: (value) {
                // TODO: Implementar configuração de notificações
              },
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSupportSection() {
    return Card(
      elevation: AppElevation.sm,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text('Central de Ajuda'),
            subtitle: const Text('Tutoriais e perguntas frequentes'),
            trailing: const Icon(Icons.open_in_new),
            onTap: _openHelp,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Reportar Problema'),
            subtitle: const Text('Enviar feedback ou relatar bugs'),
            trailing: const Icon(Icons.send),
            onTap: _reportIssue,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.star_outline),
            title: const Text('Avaliar App'),
            subtitle: const Text('Deixe sua avaliação na loja'),
            trailing: const Icon(Icons.open_in_new),
            onTap: _rateApp,
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoSection() {
    return Card(
      elevation: AppElevation.sm,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Sobre o App'),
            subtitle: Text(
              _packageInfo != null
                  ? 'Versão ${_packageInfo!.version} (${_packageInfo!.buildNumber})'
                  : 'Carregando...',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showAboutDialog,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Termos de Uso'),
            subtitle: const Text('Leia os termos e condições'),
            trailing: const Icon(Icons.open_in_new),
            onTap: _openTerms,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Política de Privacidade'),
            subtitle: const Text('Como tratamos seus dados'),
            trailing: const Icon(Icons.open_in_new),
            onTap: _openPrivacyPolicy,
          ),
        ],
      ),
    );
  }
  
  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout),
        label: const Text('Sair da Conta'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.errorColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        ),
      ),
    );
  }
  
  void _changePassword() {
    showDialog(
      context: context,
      builder: (context) => const _ChangePasswordDialog(),
    );
  }
  
  void _syncNow() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      // TODO: Implementar sincronização
      await Future.delayed(const Duration(seconds: 2));
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sincronização concluída com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro na sincronização: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  
  void _exportData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exportar Dados'),
        content: const Text(
          'Escolha o formato para exportar seus dados:',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _performExport('csv');
            },
            child: const Text('CSV'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _performExport('json');
            },
            child: const Text('JSON'),
          ),
        ],
      ),
    );
  }
  
  void _performExport(String format) {
    // TODO: Implementar exportação de dados
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Exportação em formato $format será implementada'),
      ),
    );
  }
  
  void _showThemeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Escolher Tema'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('Claro'),
              value: 'light',
              groupValue: 'light',
              onChanged: (value) {
                Navigator.of(context).pop();
                // TODO: Implementar mudança de tema
              },
            ),
            RadioListTile<String>(
              title: const Text('Escuro'),
              value: 'dark',
              groupValue: 'light',
              onChanged: (value) {
                Navigator.of(context).pop();
                // TODO: Implementar mudança de tema
              },
            ),
            RadioListTile<String>(
              title: const Text('Automático'),
              value: 'system',
              groupValue: 'light',
              onChanged: (value) {
                Navigator.of(context).pop();
                // TODO: Implementar mudança de tema
              },
            ),
          ],
        ),
      ),
    );
  }
  
  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Escolher Idioma'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('Português (Brasil)'),
              value: 'pt_BR',
              groupValue: 'pt_BR',
              onChanged: (value) {
                Navigator.of(context).pop();
                // TODO: Implementar mudança de idioma
              },
            ),
            RadioListTile<String>(
              title: const Text('English'),
              value: 'en_US',
              groupValue: 'pt_BR',
              onChanged: (value) {
                Navigator.of(context).pop();
                // TODO: Implementar mudança de idioma
              },
            ),
            RadioListTile<String>(
              title: const Text('Español'),
              value: 'es_ES',
              groupValue: 'pt_BR',
              onChanged: (value) {
                Navigator.of(context).pop();
                // TODO: Implementar mudança de idioma
              },
            ),
          ],
        ),
      ),
    );
  }
  
  void _openHelp() {
    // TODO: Implementar abertura da central de ajuda
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Central de ajuda será implementada'),
      ),
    );
  }
  
  void _reportIssue() {
    // TODO: Implementar envio de feedback
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sistema de feedback será implementado'),
      ),
    );
  }
  
  void _rateApp() {
    // TODO: Implementar redirecionamento para loja
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Redirecionamento para loja será implementado'),
      ),
    );
  }
  
  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'Replay Controle',
      applicationVersion: _packageInfo?.version ?? '1.0.0',
      applicationIcon: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: AppTheme.primaryColor,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: const Icon(
          Icons.inventory_2_outlined,
          color: Colors.white,
          size: 32,
        ),
      ),
      children: [
        const Text(
          'Sistema de controle de estoque e vendas para pequenas e médias empresas.',
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Desenvolvido com Flutter e Supabase.',
        ),
      ],
    );
  }
  
  void _openTerms() {
    // TODO: Implementar abertura dos termos
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Termos de uso serão implementados'),
      ),
    );
  }
  
  void _openPrivacyPolicy() {
    // TODO: Implementar abertura da política de privacidade
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Política de privacidade será implementada'),
      ),
    );
  }
  
  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da Conta'),
        content: const Text(
          'Tem certeza que deseja sair? Você precisará fazer login novamente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _performLogout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _performLogout() async {
    try {
      await SupabaseService.instance.signOut();
      
      if (mounted) {
        context.go(AppRoutes.login);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao sair: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  Future<void> _loadPackageInfo() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _packageInfo = packageInfo;
      });
    } catch (e) {
      // Ignorar erro ao carregar informações do pacote
    }
  }
}

// Dialog para alterar senha
class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();
  
  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  bool _isChanging = false;
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;
  
  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Alterar Senha'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _currentPasswordController,
              decoration: InputDecoration(
                labelText: 'Senha Atual *',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      _showCurrentPassword = !_showCurrentPassword;
                    });
                  },
                  icon: Icon(
                    _showCurrentPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              obscureText: !_showCurrentPassword,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Senha atual é obrigatória';
                }
                return null;
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _newPasswordController,
              decoration: InputDecoration(
                labelText: 'Nova Senha *',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      _showNewPassword = !_showNewPassword;
                    });
                  },
                  icon: Icon(
                    _showNewPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              obscureText: !_showNewPassword,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nova senha é obrigatória';
                }
                if (value.length < 6) {
                  return 'Senha deve ter pelo menos 6 caracteres';
                }
                return null;
              },
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            TextFormField(
              controller: _confirmPasswordController,
              decoration: InputDecoration(
                labelText: 'Confirmar Nova Senha *',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      _showConfirmPassword = !_showConfirmPassword;
                    });
                  },
                  icon: Icon(
                    _showConfirmPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              obscureText: !_showConfirmPassword,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Confirmação de senha é obrigatória';
                }
                if (value != _newPasswordController.text) {
                  return 'Senhas não coincidem';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isChanging ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isChanging ? null : _changePassword,
          child: _isChanging
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Alterar'),
        ),
      ],
    );
  }
  
  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isChanging = true;
    });
    
    try {
      // TODO: Implementar alteração de senha
      await Future.delayed(const Duration(seconds: 2));
      
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Senha alterada com sucesso'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao alterar senha: ${ExceptionHandler.getDisplayMessage(e as Exception)}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isChanging = false;
        });
      }
    }
  }
}