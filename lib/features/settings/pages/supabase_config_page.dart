import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/sync_service.dart';
import '../../../core/widgets/custom_app_bar.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_overlay.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/snackbar_utils.dart';

class SupabaseConfigPage extends ConsumerStatefulWidget {
  const SupabaseConfigPage({super.key});

  @override
  ConsumerState<SupabaseConfigPage> createState() => _SupabaseConfigPageState();
}

class _SupabaseConfigPageState extends ConsumerState<SupabaseConfigPage> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();
  final _anonKeyController = TextEditingController();
  final _serviceRoleKeyController = TextEditingController();
  
  bool _isLoading = false;
  bool _isConnected = false;
  bool _showServiceRoleKey = false;
  
  @override
  void initState() {
    super.initState();
    _loadCurrentConfig();
    _checkConnection();
  }
  
  @override
  void dispose() {
    _urlController.dispose();
    _anonKeyController.dispose();
    _serviceRoleKeyController.dispose();
    super.dispose();
  }
  
  void _loadCurrentConfig() {
    _urlController.text = AppConfig.supabaseUrl;
    _anonKeyController.text = AppConfig.supabaseAnonKey;
  }
  
  Future<void> _checkConnection() async {
    try {
      _isConnected = SupabaseService.instance.isAuthenticated;
      if (mounted) setState(() {});
    } catch (e) {
      _isConnected = false;
      if (mounted) setState(() {});
    }
  }
  
  Future<void> _testConnection() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      // Temporarily update config for testing
      final originalUrl = AppConfig.supabaseUrl;
      final originalKey = AppConfig.supabaseAnonKey;
      
      // Test connection with new credentials
      await SupabaseService.testConnection(
        url: _urlController.text.trim(),
        anonKey: _anonKeyController.text.trim(),
      );
      
      _isConnected = true;
      
      if (mounted) {
        SnackbarUtils.showSuccess(
          context,
          'Conexão testada com sucesso!',
        );
      }
    } catch (e) {
      _isConnected = false;
      
      if (mounted) {
        SnackbarUtils.showError(
          context,
          'Erro ao testar conexão: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  
  Future<void> _saveConfiguration() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      // Save configuration
      await AppConfig.updateSupabaseConfig(
        url: _urlController.text.trim(),
        anonKey: _anonKeyController.text.trim(),
      );
      
      // Reinitialize Supabase with new config
      await SupabaseService.initialize();
      
      // Restart sync service
      SyncService.instance.dispose();
      SyncService.instance.initialize(AppDatabase.instance);
      
      if (mounted) {
        SnackbarUtils.showSuccess(
          context,
          'Configuração salva com sucesso!',
        );
        
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        SnackbarUtils.showError(
          context,
          'Erro ao salvar configuração: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  
  Future<void> _syncNow() async {
    if (!_isConnected) {
      SnackbarUtils.showWarning(
        context,
        'Configure e teste a conexão primeiro',
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      final result = await SyncService.instance.syncAll();
      
      if (mounted) {
        if (result.success) {
          SnackbarUtils.showSuccess(
            context,
            'Sincronização concluída com sucesso!',
          );
        } else {
          SnackbarUtils.showError(
            context,
            result.message,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        SnackbarUtils.showError(
          context,
          'Erro na sincronização: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(
        title: 'Configuração Supabase',
        showBackButton: true,
      ),
      body: LoadingOverlay(
        isLoading: _isLoading,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Status da conexão
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          _isConnected ? Icons.cloud_done : Icons.cloud_off,
                          color: _isConnected ? Colors.green : Colors.red,
                          size: 32,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isConnected ? 'Conectado' : 'Desconectado',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: _isConnected ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                _isConnected
                                    ? 'Supabase configurado e funcionando'
                                    : 'Configure as credenciais do Supabase',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Configurações
                Text(
                  'Configurações do Supabase',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                
                const SizedBox(height: 16),
                
                // URL do Supabase
                CustomTextField(
                  controller: _urlController,
                  label: 'URL do Supabase',
                  hint: 'https://seu-projeto.supabase.co',
                  prefixIcon: Icons.link,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'URL é obrigatória';
                    }
                    if (!Validators.isValidUrl(value)) {
                      return 'URL inválida';
                    }
                    return null;
                  },
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.content_paste),
                    onPressed: () async {
                      final data = await Clipboard.getData('text/plain');
                      if (data?.text != null) {
                        _urlController.text = data!.text!;
                      }
                    },
                    tooltip: 'Colar da área de transferência',
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Chave Anônima
                CustomTextField(
                  controller: _anonKeyController,
                  label: 'Chave Anônima (anon key)',
                  hint: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...',
                  prefixIcon: Icons.key,
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Chave anônima é obrigatória';
                    }
                    if (value.length < 100) {
                      return 'Chave anônima muito curta';
                    }
                    return null;
                  },
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.content_paste),
                    onPressed: () async {
                      final data = await Clipboard.getData('text/plain');
                      if (data?.text != null) {
                        _anonKeyController.text = data!.text!;
                      }
                    },
                    tooltip: 'Colar da área de transferência',
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Chave de Serviço (opcional)
                ExpansionTile(
                  title: const Text('Configurações Avançadas'),
                  subtitle: const Text('Chave de serviço (opcional)'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: CustomTextField(
                        controller: _serviceRoleKeyController,
                        label: 'Chave de Serviço (service_role)',
                        hint: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...',
                        prefixIcon: Icons.admin_panel_settings,
                        maxLines: 3,
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.content_paste),
                          onPressed: () async {
                            final data = await Clipboard.getData('text/plain');
                            if (data?.text != null) {
                              _serviceRoleKeyController.text = data!.text!;
                            }
                          },
                          tooltip: 'Colar da área de transferência',
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'A chave de serviço é necessária apenas para operações administrativas. Use com cuidado!',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                // Botões de ação
                Row(
                  children: [
                    Expanded(
                      child: CustomButton(
                        text: 'Testar Conexão',
                        onPressed: _testConnection,
                        variant: ButtonVariant.outlined,
                        icon: Icons.wifi_protected_setup,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: CustomButton(
                        text: 'Salvar',
                        onPressed: _saveConfiguration,
                        icon: Icons.save,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Sincronização
                if (_isConnected) ...[
                  const Divider(),
                  const SizedBox(height: 16),
                  
                  Text(
                    'Sincronização',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  
                  const SizedBox(height: 16),
                  
                  CustomButton(
                    text: 'Sincronizar Agora',
                    onPressed: _syncNow,
                    variant: ButtonVariant.filled,
                    icon: Icons.sync,
                    width: double.infinity,
                  ),
                  
                  const SizedBox(height: 8),
                  
                  Text(
                    'Sincroniza todos os dados entre o dispositivo e o Supabase',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
                
                const SizedBox(height: 24),
                
                // Informações de ajuda
                Card(
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Colors.blue.shade700,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Como obter as credenciais',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '1. Acesse seu projeto no Supabase Dashboard\n'
                          '2. Vá em Settings > API\n'
                          '3. Copie a URL e a chave anônima\n'
                          '4. Cole aqui e teste a conexão',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}