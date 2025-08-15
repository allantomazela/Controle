import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';

/// Serviço centralizado de segurança
/// Implementa práticas de segurança como rate limiting, sanitização e validação
class SecurityService {
  static SecurityService? _instance;
  static SecurityService get instance => _instance ??= SecurityService._();
  
  SecurityService._();

  // Rate limiting - controla tentativas de login
  final Map<String, List<DateTime>> _loginAttempts = {};
  final Map<String, DateTime> _blockedUsers = {};
  
  // Configurações de segurança
  static const int _maxLoginAttempts = 5;
  static const Duration _blockDuration = Duration(minutes: 15);
  static const Duration _attemptWindow = Duration(minutes: 5);


  /// Verifica se um usuário está bloqueado por muitas tentativas de login
  bool isUserBlocked(String identifier) {
    final blockedUntil = _blockedUsers[identifier];
    if (blockedUntil == null) return false;
    
    if (DateTime.now().isAfter(blockedUntil)) {
      _blockedUsers.remove(identifier);
      _loginAttempts.remove(identifier);
      return false;
    }
    
    return true;
  }

  /// Registra uma tentativa de login falhada
  void recordFailedLoginAttempt(String identifier) {
    final now = DateTime.now();
    
    // Remove tentativas antigas (fora da janela de tempo)
    _loginAttempts[identifier] = (_loginAttempts[identifier] ?? [])
        .where((attempt) => now.difference(attempt) < _attemptWindow)
        .toList();
    
    // Adiciona nova tentativa
    _loginAttempts[identifier]!.add(now);
    
    // Verifica se deve bloquear o usuário
    if (_loginAttempts[identifier]!.length >= _maxLoginAttempts) {
      _blockedUsers[identifier] = now.add(_blockDuration);
      
      if (kDebugMode) {
        print('Usuário $identifier bloqueado por ${_blockDuration.inMinutes} minutos');
      }
    }
  }

  /// Limpa tentativas de login após sucesso
  void clearLoginAttempts(String identifier) {
    _loginAttempts.remove(identifier);
    _blockedUsers.remove(identifier);
  }

  /// Verifica se um usuário pode tentar fazer login
  bool canAttemptLogin(String identifier) {
    return !isUserBlocked(identifier);
  }

  /// Registra uma tentativa de login
  void recordLoginAttempt(String identifier) {
    recordFailedLoginAttempt(identifier);
  }

  /// Sanitiza entrada do usuário (método de instância)
  String sanitizeUserInput(String input) {
    return SecurityService.sanitizeInput(input);
  }

  /// Calcula entropia da senha
  double calculatePasswordEntropy(String password) {
    if (password.isEmpty) return 0;
    
    int charsetSize = 0;
    
    // Verifica tipos de caracteres presentes
    if (RegExp(r'[a-z]').hasMatch(password)) charsetSize += 26;
    if (RegExp(r'[A-Z]').hasMatch(password)) charsetSize += 26;
    if (RegExp(r'[0-9]').hasMatch(password)) charsetSize += 10;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password)) charsetSize += 32;
    
    // Entropia = log2(charset^length)
    return password.length * (log(charsetSize) / log(2));
  }

  /// Valida força da senha
  PasswordStrength validatePasswordStrength(String password) {
    final entropy = calculatePasswordEntropy(password);
    
    if (entropy < 30) return PasswordStrength.veryWeak;
    if (entropy < 40) return PasswordStrength.weak;
    if (entropy < 50) return PasswordStrength.medium;
    if (entropy < 60) return PasswordStrength.strong;
    return PasswordStrength.veryStrong;
  }

  /// Sanitiza entrada do usuário para prevenir ataques
  static String sanitizeInput(String input) {
    if (input.isEmpty) return input;
    return input
        .trim()
        // Remove caracteres HTML perigosos
        .replaceAll(RegExp(r'[<>"\\]'), '')
        // Remove caracteres de controle
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        // Normaliza espaços em branco
        .replaceAll(RegExp(r'\s+'), ' ')
        // Remove scripts potenciais
        .replaceAll(RegExp(r'(javascript|vbscript|onload|onerror):', caseSensitive: false), '')
        // Limita tamanho
        .substring(0, input.length > 1000 ? 1000 : input.length);
  }

  /// Gera hash seguro da senha
  String hashPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Gera salt aleatório
  String generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (i) => random.nextInt(256));
    return base64Encode(bytes);
  }

  /// Valida formato de email
  bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}\$').hasMatch(email);
  }

  /// Gera token seguro
  String generateSecureToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (i) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Calcula força da senha
  static Map<String, dynamic> calculatePasswordStrength(String password) {
    int score = 0;
    List<String> feedback = [];
    
    // Comprimento
    if (password.length >= 8) {
      score += 1;
    } else {
      feedback.add('Use pelo menos 8 caracteres');
    }
    
    // Caracteres especiais
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password)) {
      score += 1;
    } else {
      feedback.add('Inclua caracteres especiais');
    }
    
    // Números
    if (RegExp(r'[0-9]').hasMatch(password)) {
      score += 1;
    } else {
      feedback.add('Inclua números');
    }
    
    // Letras maiúsculas
    if (RegExp(r'[A-Z]').hasMatch(password)) {
      score += 1;
    } else {
      feedback.add('Inclua letras maiúsculas');
    }
    
    // Letras minúsculas
    if (RegExp(r'[a-z]').hasMatch(password)) {
      score += 1;
    } else {
      feedback.add('Inclua letras minúsculas');
    }
    
    // Diversidade de caracteres
    if (password.length > 12) {
      score += 1;
    }
    
    String strength;
    if (score <= 2) {
      strength = 'Fraca';
    } else if (score <= 4) {
      strength = 'Média';
    } else {
      strength = 'Forte';
    }
    
    return {
      'score': score,
      'strength': strength,
      'feedback': feedback,
    };
  }

  /// Registra eventos de segurança
  static void logSecurityEvent(SecurityEventType eventType, String event, Map<String, dynamic> data) {
    final logData = {
      'timestamp': DateTime.now().toIso8601String(),
      'eventType': eventType.toString(),
      'event': event,
      'data': data,
      'environment': AppConfig.environment,
    };
    
    if (kDebugMode) {
      print('Security Event: ${jsonEncode(logData)}');
    }
    
    // TODO: Em produção, enviar para sistema de logging
  }

  /// Registra eventos de segurança (versão simplificada)
  static void logSecurityEventSimple(String event, Map<String, dynamic> data) {
    final logData = {
      'timestamp': DateTime.now().toIso8601String(),
      'event': event,
      'data': data,
      'environment': AppConfig.environment,
    };
    
    if (kDebugMode) {
      print('Security Event: ${jsonEncode(logData)}');
    }
    
    // TODO: Em produção, enviar para sistema de logging
  }

  /// Valida se uma string contém apenas caracteres seguros
  bool isSafeString(String input) {
    // Verifica caracteres perigosos
    final dangerousPatterns = [
      RegExp(r'[<>"\\]'),
      RegExp(r'(javascript|vbscript|onload|onerror):', caseSensitive: false),
      RegExp(r'[\x00-\x1F\x7F]'),
      RegExp(r'(union|select|insert|update|delete|drop|create|alter)', caseSensitive: false),
    ];
    
    for (final pattern in dangerousPatterns) {
      if (pattern.hasMatch(input)) {
        return false;
      }
    }
    
    return true;
  }

  /// Valida contexto de autenticação
  bool validateAuthContext(Map<String, dynamic> context) {
    // Verifica se está em ambiente de produção
    if (AppConfig.isProduction) {
      // Em produção, validações mais rigorosas
      if (!context.containsKey('userAgent') || 
          !context.containsKey('ipAddress') ||
          !context.containsKey('timestamp')) {
        return false;
      }
      
      // Valida timestamp (não pode ser muito antigo)
      final timestamp = DateTime.tryParse(context['timestamp'] ?? '');
      if (timestamp == null || 
          DateTime.now().difference(timestamp).inMinutes > 5) {
        return false;
      }
    }
    
    return true;
  }

  /// Gera código de verificação seguro
  String generateVerificationCode() {
    final random = DateTime.now().millisecondsSinceEpoch;
    return (random % 900000 + 100000).toString();
  }

  /// Valida formato de token
  bool isValidTokenFormat(String token) {
    // Token deve ter pelo menos 32 caracteres e conter apenas caracteres alfanuméricos e alguns especiais
    return RegExp(r'^[a-zA-Z0-9._-]{32,}\$').hasMatch(token);
  }

  /// Valida URL de redirecionamento
  bool isValidRedirectUrl(String url) {
    try {
      final uri = Uri.parse(url);
      
      // Em produção, apenas URLs HTTPS são permitidas
      if (AppConfig.isProduction && uri.scheme != 'https') {
        return false;
      }
      
      // Lista de domínios permitidos (configurável)
      final allowedDomains = ['localhost', 'app.exemplo.com'];
      
      return allowedDomains.any((domain) => 
          uri.host == domain || uri.host.endsWith('.\$domain'));
    } catch (e) {
      return false;
    }
  }

  /// Limpa dados de segurança (para testes)
  void clearSecurityData() {
    _loginAttempts.clear();
    _blockedUsers.clear();
  }
}

/// Enum para força da senha
enum PasswordStrength {
  veryWeak,
  weak,
  medium,
  strong,
  veryStrong,
}

/// Enum para tipos de eventos de segurança
enum SecurityEventType {
  loginSuccess,
  loginFailure,
  registrationSuccess,
  registrationFailure,
  userRegistration,
  passwordChange,
  accountLocked,
  suspiciousActivity,
  dataAccess,
  dataModification,
  permissionDenied,
}