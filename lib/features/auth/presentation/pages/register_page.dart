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

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptTerms = false;
  String? _errorMessage;
  String? _successMessage;
  Map<String, dynamic>? _passwordStrength;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Criar Conta'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              // Header
              _buildHeader(),
              
              const SizedBox(height: AppSpacing.xl),
              
              // Formulário de registro
              _buildRegisterForm(),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Link para login
              _buildLoginLink(),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildHeader() {
    return Column(
      children: [
        // Ícone
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.person_add_rounded,
            size: 40,
            color: AppTheme.primaryColor,
          ),
        ),
        
        const SizedBox(height: AppSpacing.md),
        
        // Título
        Text(
          'Criar sua conta',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        
        const SizedBox(height: AppSpacing.sm),
        
        // Subtítulo
        Text(
          'Preencha os dados abaixo para começar',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppTheme.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
  
  Widget _buildRegisterForm() {
    return Card(
      elevation: AppElevation.md,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Mensagens de erro e sucesso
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
              
              AnimatedFeedbackWidget(
                message: _successMessage,
                type: FeedbackType.success,
                autoDismissDuration: const Duration(seconds: 4),
                onDismiss: () {
                  setState(() {
                    _successMessage = null;
                  });
                },
              ),
              
              // Campo de nome
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nome completo',
                  hintText: 'Digite seu nome completo',
                  prefixIcon: Icon(Icons.person_outlined),
                ),
                validator: Validators.fullName,
              ),
              
              const SizedBox(height: AppSpacing.md),
              
              // Campo de email
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'Digite seu email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: Validators.email,
              ),
              
              const SizedBox(height: AppSpacing.md),
              
              // Campo de senha
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                onChanged: _validatePasswordStrength,
                decoration: InputDecoration(
                  labelText: 'Senha',
                  hintText: 'Digite sua senha',
                  prefixIcon: const Icon(Icons.lock_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  final basicValidation = Validators.password(value);
                  if (basicValidation != null) return basicValidation;
                  
                  // Validação adicional de força da senha
                  final strength = SecurityService.calculatePasswordStrength(value!);
                  if (strength == PasswordStrength.weak) {
                    return 'Senha muito fraca. Use uma senha mais forte.';
                  }
                  
                  return null;
                },
              ),
              
              
              // Password strength indicator
              if (_passwordStrength != null) ..[
                const SizedBox(height: AppSpacing.sm),
                _buildPasswordStrengthIndicator(),
              ],
              
              const SizedBox(height: AppSpacing.md),
              
              // Campo de confirmação de senha
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _handleRegister(),
                decoration: InputDecoration(
                  labelText: 'Confirmar senha',
                  hintText: 'Digite novamente sua senha',
                  prefixIcon: const Icon(Icons.lock_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  ),
                ),
                validator: (value) => Validators.confirmPassword(value, _passwordController.text),
              ),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Checkbox de termos
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _acceptTerms,
                    onChanged: (value) {
                      setState(() {
                        _acceptTerms = value ?? false;
                      });
                    },
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _acceptTerms = !_acceptTerms;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: RichText(
                          text: TextSpan(
                            style: Theme.of(context).textTheme.bodyMedium,
                            children: [
                              const TextSpan(
                                text: 'Eu aceito os ',
                              ),
                              TextSpan(
                                text: 'Termos de Uso',
                                style: TextStyle(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              const TextSpan(
                                text: ' e a ',
                              ),
                              TextSpan(
                                text: 'Política de Privacidade',
                                style: TextStyle(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.w600,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: AppSpacing.lg),
              
              // Botão de registro
              LoadingButton(
                onPressed: _acceptTerms ? _handleRegister : null,
                text: 'Criar Conta',
                isLoading: _isLoading,
                width: double.infinity,
                height: 50,
                icon: const Icon(Icons.person_add, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Já tem uma conta? ',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        TextButton(
          onPressed: () => context.pop(),
          child: const Text(
            'Fazer login',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
  
  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    // Additional validation before submission
    if (!_validateRegistrationData()) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });
    
    try {
      // Sanitizar entradas
      final sanitizedEmail = SecurityService.sanitizeInput(_emailController.text.trim());
      final sanitizedName = SecurityService.sanitizeInput(_nameController.text.trim());
      
      // Verificar força da senha
      final passwordStrength = SecurityService.calculatePasswordStrength(_passwordController.text);
      if (passwordStrength == PasswordStrength.weak) {
        throw const ValidationException('Senha muito fraca. Use uma senha mais forte.');
      }
      
      await SupabaseService.instance.signUpWithEmailAndPassword(
        email: sanitizedEmail,
        password: _passwordController.text,
        fullName: sanitizedName,
      );
      
      // Registrar evento de sucesso
      SecurityService.logSecurityEvent(
        SecurityEventType.userRegistration,
        'Usuário registrado com sucesso',
        {
          'email': sanitizedEmail,
          'name': sanitizedName,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
      
      setState(() {
        _successMessage = 'Conta criada com sucesso! Verifique seu email para confirmar a conta.';
      });
      
      ToastService.showSuccess(context, 'Conta criada com sucesso!');
      
      // Limpar formulário
      _formKey.currentState!.reset();
      _nameController.clear();
      _emailController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();
      _acceptTerms = false;
      
      // Navegar para login após 3 segundos
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          context.pop();
        }
      });
      
    } catch (e) {
      // Registrar evento de falha com mais detalhes
      SecurityService.logSecurityEventSimple(
        'Falha no registro',
        {
          'email': _emailController.text.trim(),
          'error': e.toString(),
          'timestamp': DateTime.now().toIso8601String(),
          'errorType': e.runtimeType.toString(),
        },
      );
      
      setState(() {
        _errorMessage = ExceptionHandler.getDisplayMessage(
          e is AppException ? e : AppException(e.toString()),
        );
      });
      
      // Mostrar orientação específica para erros comuns
      _showRegistrationErrorGuidance(e);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  
  bool _validateRegistrationData() {
    if (!_acceptTerms) {
      setState(() {
        _errorMessage = 'Você deve aceitar os termos de uso para continuar';
      });
      return false;
    }
    
    // Validação adicional de email
    final email = _emailController.text.trim();
    if (email.isEmpty || !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      setState(() {
        _errorMessage = 'Por favor, insira um email válido';
      });
      return false;
    }
    
    // Validação de nome
    final name = _nameController.text.trim();
    if (name.length < 2) {
      setState(() {
        _errorMessage = 'Nome deve ter pelo menos 2 caracteres';
      });
      return false;
    }
    
    return true;
  }
  
  void _showRegistrationErrorGuidance(dynamic error) {
    String guidance = '';
    
    if (error.toString().contains('email')) {
      guidance = 'Verifique se o email está correto e não está em uso.';
    } else if (error.toString().contains('password')) {
      guidance = 'Verifique se a senha atende aos requisitos de segurança.';
    } else if (error.toString().contains('network')) {
      guidance = 'Verifique sua conexão com a internet e tente novamente.';
    } else {
      guidance = 'Tente novamente em alguns instantes.';
    }
    
    if (guidance.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(guidance),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }
  
  void _validatePasswordStrength(String password) {
    if (password.isEmpty) {
      setState(() {
        _passwordStrength = null;
      });
      return;
    }
    
    final strength = SecurityService.calculatePasswordStrength(password);
    setState(() {
      _passwordStrength = {
        'strength': strength,
        'score': _getPasswordScore(strength),
        'feedback': _getPasswordFeedback(strength),
      };
    });
  }
  
  int _getPasswordScore(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.weak:
        return 1;
      case PasswordStrength.medium:
        return 2;
      case PasswordStrength.strong:
        return 3;
      case PasswordStrength.veryStrong:
        return 4;
    }
  }
  
  String _getPasswordFeedback(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.weak:
        return 'Muito fraca';
      case PasswordStrength.medium:
        return 'Média';
      case PasswordStrength.strong:
        return 'Forte';
      case PasswordStrength.veryStrong:
        return 'Muito forte';
    }
  }
  
  Widget _buildPasswordStrengthIndicator() {
    if (_passwordStrength == null) return const SizedBox.shrink();
    
    final score = _passwordStrength!['score'] as int;
    final feedback = _passwordStrength!['feedback'] as String;
    
    Color getStrengthColor() {
      switch (score) {
        case 1:
          return Colors.red;
        case 2:
          return Colors.orange;
        case 3:
          return Colors.blue;
        case 4:
          return Colors.green;
        default:
          return Colors.grey;
      }
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Força da senha: ',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              feedback,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: getStrengthColor(),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: score / 4,
          backgroundColor: Colors.grey.shade300,
          valueColor: AlwaysStoppedAnimation<Color>(getStrengthColor()),
        ),
      ],
    );
  }
}