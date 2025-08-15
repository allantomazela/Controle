import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/services/security_service.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../shared/components/error_page.dart';
import '../../../../shared/components/feedback_widget.dart';
import '../../../../shared/components/toast_service.dart';
import '../../../../shared/components/loading_widget.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  int _loginAttempts = 0;
  DateTime? _lastAttempt;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Responsivo: ajustar layout para diferentes tamanhos de tela
            final isWideScreen = screenWidth > 600;
            final maxWidth = isWideScreen ? 400.0 : screenWidth * 0.9;
            
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: screenHeight * 0.05,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: maxWidth,
                    minHeight: constraints.maxHeight - (screenHeight * 0.1),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo e título
                      _buildHeader(),
                      
                      SizedBox(height: screenHeight * 0.06),
                      
                      // Formulário de login
                      _buildLoginForm(),
                      
                      const SizedBox(height: AppSpacing.xl),
                      
                      // Links de navegação
                      _buildNavigationLinks(),
                      
                      const SizedBox(height: AppSpacing.lg),
                      
                      // Informações da versão
                      _buildVersionInfo(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
  
  Widget _buildHeader() {
    return Column(
      children: [
        // Logo com animação sutil
        Hero(
          tag: 'app_logo',
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.primaryColor,
                  AppTheme.primaryColor.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(AppRadius.xl),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withOpacity(0.3),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  blurRadius: 40,
                  offset: const Offset(0, 20),
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(
              Icons.inventory_2_rounded,
              size: 60,
              color: Colors.white,
            ),
          ),
        ),
        
        const SizedBox(height: AppSpacing.xl),
        
        // Título principal
        Text(
          AppConfig.appName,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.primaryColor,
            letterSpacing: -0.5,
          ),
          textAlign: TextAlign.center,
        ),
        
        const SizedBox(height: AppSpacing.sm),
        
        // Subtítulo com melhor hierarquia visual
        Text(
          'Sistema de Gestão Integrada',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.2,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
  
  Widget _buildLoginForm() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Título do formulário com melhor tipografia
              Text(
                'Bem-vindo de volta',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: AppSpacing.sm),
              
              Text(
                'Entre com suas credenciais para continuar',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Error/Success message
              AnimatedFeedbackWidget(
                message: _errorMessage,
                type: FeedbackType.error,
                autoDismissDuration: const Duration(seconds: 5),
                onDismiss: () {
                  setState(() {
                    _errorMessage = null;
                  });
                },
              ),
              
              // Campo de email com design melhorado
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Email',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: 'Digite seu email',
                      prefixIcon: Icon(
                        Icons.email_outlined,
                        color: AppTheme.textSecondary,
                      ),
                      filled: true,
                      fillColor: AppTheme.surfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide(
                          color: AppTheme.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor,
                          width: 2,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide(
                          color: AppTheme.errorColor,
                          width: 1,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md,
                      ),
                    ),
                    validator: Validators.email,
                  ),
                ],
              ),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Campo de senha com design melhorado
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Senha',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _handleLogin(),
                    decoration: InputDecoration(
                      hintText: 'Digite sua senha',
                      prefixIcon: Icon(
                        Icons.lock_outlined,
                        color: AppTheme.textSecondary,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppTheme.textSecondary,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      filled: true,
                      fillColor: AppTheme.surfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide(
                          color: AppTheme.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor,
                          width: 2,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: BorderSide(
                          color: AppTheme.errorColor,
                          width: 1,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md,
                      ),
                    ),
                    validator: Validators.password,
                  ),
                ],
              ),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Botão de login com design moderno
              LoadingButton(
                onPressed: _handleLogin,
                text: 'Entrar',
                isLoading: _isLoading,
                width: double.infinity,
                backgroundColor: AppTheme.primaryColor,
                icon: const Icon(Icons.login, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildNavigationLinks() {
    return Column(
      children: [
        // Link para esqueci a senha com melhor design
        TextButton(
          onPressed: () => context.push('/forgot-password'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
          ),
          child: Text(
            'Esqueci minha senha',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        
        const SizedBox(height: AppSpacing.lg),
        
        // Divisor com melhor estilo
        Row(
          children: [
            Expanded(
              child: Container(
                height: 1,
                color: AppTheme.borderColor,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(
                'ou',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(
              child: Container(
                height: 1,
                color: AppTheme.borderColor,
              ),
            ),
          ],
        ),
        
        const SizedBox(height: AppSpacing.lg),
        
        // Link para criar conta com melhor hierarquia visual
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: AppTheme.borderColor,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Não tem uma conta? ',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
              GestureDetector(
                onTap: () => context.push('/register'),
                child: Text(
                  'Criar conta',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildVersionInfo() {
    return Center(
      child: Text(
        'Versão ${AppConfig.appVersion}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppTheme.textSecondary.withOpacity(0.7),
          fontSize: 12,
        ),
      ),
    );
  }
  
  bool _shouldBlockLogin() {
    if (_loginAttempts >= 5) {
      if (_lastAttempt != null) {
        final timeDiff = DateTime.now().difference(_lastAttempt!);
        return timeDiff.inMinutes < 15;
      }
    }
    return false;
  }

  void _showErrorGuidance(dynamic error) {
    // Show specific guidance based on error type
    if (error.toString().contains('invalid-email')) {
      setState(() {
        _errorMessage = 'Email inválido. Verifique o formato do email.';
      });
    } else if (error.toString().contains('user-not-found')) {
      setState(() {
        _errorMessage = 'Usuário não encontrado. Verifique o email ou crie uma conta.';
      });
    } else if (error.toString().contains('wrong-password')) {
      setState(() {
        _errorMessage = 'Senha incorreta. Tente novamente ou redefina sua senha.';
      });
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    
    // Rate limiting check
    if (_shouldBlockLogin()) {
      setState(() {
        _errorMessage = 'Muitas tentativas de login. Tente novamente em 15 minutos.';
      });
      return;
    }
    
    // Verificar rate limiting
    if (!SecurityService.instance.canAttemptLogin(email)) {
      setState(() {
        _errorMessage = 'Muitas tentativas de login. Tente novamente em 15 minutos.';
      });
      return;
    }
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    
    try {
      // Sanitizar entrada
      final sanitizedEmail = SecurityService.sanitizeInput(email);
      
      // Registrar tentativa de login
      SecurityService.instance.recordLoginAttempt(sanitizedEmail);
      
      await SupabaseService.instance.signInWithEmailAndPassword(
        email: sanitizedEmail,
        password: password,
      );
      
      // Login bem-sucedido - limpar tentativas
      _loginAttempts = 0;
      _lastAttempt = null;
      SecurityService.instance.clearLoginAttempts(sanitizedEmail);
      
      // Registrar evento de segurança
      SecurityService.logSecurityEventSimple(
        'Login bem-sucedido',
        {'email': sanitizedEmail},
      );
      
      if (mounted) {
        ToastService.showSuccess(context, 'Login realizado com sucesso!');
        context.go('/dashboard');
      }
    } catch (e) {
      if (mounted) {
        // Increment login attempts
        _loginAttempts++;
        _lastAttempt = DateTime.now();
        
        // Registrar falha de login
        SecurityService.logSecurityEventSimple(
          'Falha no login',
          {
            'email': email, 
            'error': e.toString(),
            'attempts': _loginAttempts,
            'timestamp': DateTime.now().toIso8601String(),
          },
        );
        
        setState(() {
          _errorMessage = ExceptionHandler.getDisplayMessage(
            e is AppException ? e : AppException(e.toString()),
          );
        });
        
        // Show specific guidance for common errors
        _showErrorGuidance(e);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}