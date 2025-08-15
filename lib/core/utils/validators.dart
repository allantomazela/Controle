import 'dart:convert';
import 'package:flutter/services.dart';

/// Classe utilitária para validação de formulários
class Validators {
  static const int _minPasswordLength = 8;
  static const int _maxEmailLength = 254;

  /// Validação de email
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email é obrigatório';
    }

    final email = value.trim();
    
    if (email.length > _maxEmailLength) {
      return 'Email muito longo';
    }

    // Regex para email
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

    if (!emailRegex.hasMatch(email)) {
      return 'Email inválido';
    }

    return null;
  }

  /// Validação de senha
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Senha é obrigatória';
    }

    if (value.length < _minPasswordLength) {
      return 'Senha deve ter pelo menos $_minPasswordLength caracteres';
    }

    // Verificar se contém pelo menos uma letra minúscula
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Senha deve conter pelo menos uma letra minúscula';
    }

    // Verificar se contém pelo menos uma letra maiúscula
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Senha deve conter pelo menos uma letra maiúscula';
    }

    // Verificar se contém pelo menos um número
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Senha deve conter pelo menos um número';
    }

    return null;
  }

  /// Validação de nome completo
  static String? fullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nome é obrigatório';
    }

    final name = value.trim();
    
    if (name.length < 2) {
      return 'Nome deve ter pelo menos 2 caracteres';
    }

    if (name.length > 100) {
      return 'Nome muito longo';
    }

    // Verificar se contém apenas letras e espaços
    if (!RegExp(r'^[a-zA-ZÀ-ÿ\s]+$').hasMatch(name)) {
      return 'Nome deve conter apenas letras';
    }

    // Verificar se tem pelo menos nome e sobrenome
    if (name.split(' ').where((part) => part.isNotEmpty).length < 2) {
      return 'Digite nome e sobrenome';
    }

    return null;
  }

  /// Validação de telefone brasileiro
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Campo opcional
    }

    final phone = value.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (phone.length != 10 && phone.length != 11) {
      return 'Telefone deve ter 10 ou 11 dígitos';
    }

    // Verificar se é um número válido
    if (phone.length == 11 && !phone.startsWith('1')) {
      if (!['2', '3', '4', '5', '6', '7', '8', '9'].contains(phone[2])) {
        return 'Número de celular inválido';
      }
    }

    return null;
  }

  /// Validação de CPF
  static String? cpf(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Campo opcional
    }

    final cpf = value.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (cpf.length != 11) {
      return 'CPF deve ter 11 dígitos';
    }

    // Verificar se todos os dígitos são iguais
    if (RegExp(r'^(\d)\1*$').hasMatch(cpf)) {
      return 'CPF inválido';
    }

    // Validar dígitos verificadores
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += int.parse(cpf[i]) * (10 - i);
    }
    int digit1 = 11 - (sum % 11);
    if (digit1 >= 10) digit1 = 0;

    sum = 0;
    for (int i = 0; i < 10; i++) {
      sum += int.parse(cpf[i]) * (11 - i);
    }
    int digit2 = 11 - (sum % 11);
    if (digit2 >= 10) digit2 = 0;

    if (int.parse(cpf[9]) != digit1 || int.parse(cpf[10]) != digit2) {
      return 'CPF inválido';
    }

    return null;
  }

  /// Validação de CNPJ
  static String? cnpj(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Campo opcional
    }

    final cnpj = value.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (cnpj.length != 14) {
      return 'CNPJ deve ter 14 dígitos';
    }

    // Verificar se todos os dígitos são iguais
    if (RegExp(r'^(\d)\1*$').hasMatch(cnpj)) {
      return 'CNPJ inválido';
    }

    // Validar primeiro dígito verificador
    List<int> weights1 = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    int sum = 0;
    for (int i = 0; i < 12; i++) {
      sum += int.parse(cnpj[i]) * weights1[i];
    }
    int digit1 = sum % 11 < 2 ? 0 : 11 - (sum % 11);

    // Validar segundo dígito verificador
    List<int> weights2 = [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    sum = 0;
    for (int i = 0; i < 13; i++) {
      sum += int.parse(cnpj[i]) * weights2[i];
    }
    int digit2 = sum % 11 < 2 ? 0 : 11 - (sum % 11);

    if (int.parse(cnpj[12]) != digit1 || int.parse(cnpj[13]) != digit2) {
      return 'CNPJ inválido';
    }

    return null;
  }

  /// Validação de campo obrigatório
  static String? required(String? value, [String? fieldName]) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'Campo'} é obrigatório';
    }
    return null;
  }

  /// Validação de comprimento mínimo
  static String? Function(String?) minLength(int min, [String? fieldName]) {
    return (value) {
      if (value == null || value.length < min) {
        return '${fieldName ?? 'Campo'} deve ter pelo menos $min caracteres';
      }
      return null;
    };
  }

  /// Validação de comprimento máximo
  static String? Function(String?) maxLength(int max, [String? fieldName]) {
    return (value) {
      if (value != null && value.length > max) {
        return '${fieldName ?? 'Campo'} deve ter no máximo $max caracteres';
      }
      return null;
    };
  }

  /// Combina múltiplos validadores
  static String? Function(String?) combine(List<String? Function(String?)> validators) {
    return (value) {
      for (final validator in validators) {
        final result = validator(value);
        if (result != null) return result;
      }
      return null;
    };
  }
  
  /// Validação de confirmação de senha
  static String? confirmPassword(String? value, String originalPassword) {
    if (value == null || value.isEmpty) {
      return 'Confirmação de senha é obrigatória';
    }
    if (value != originalPassword) {
      return 'Senhas não coincidem';
    }
    return null;
  }
}

/// Classe para formatadores de entrada
class InputFormatters {
  /// Formatador para telefone brasileiro
  static TextInputFormatter phone() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final text = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
      
      if (text.length <= 10) {
        // Formato: (XX) XXXX-XXXX
        if (text.length >= 6) {
          return TextEditingValue(
            text: '(${text.substring(0, 2)}) ${text.substring(2, 6)}-${text.substring(6)}',
            selection: TextSelection.collapsed(offset: text.length + 4),
          );
        } else if (text.length >= 2) {
          return TextEditingValue(
            text: '(${text.substring(0, 2)}) ${text.substring(2)}',
            selection: TextSelection.collapsed(offset: text.length + 3),
          );
        }
      } else {
        // Formato: (XX) 9XXXX-XXXX
        return TextEditingValue(
          text: '(${text.substring(0, 2)}) ${text.substring(2, 7)}-${text.substring(7, 11)}',
          selection: TextSelection.collapsed(offset: 15),
        );
      }
      
      return newValue;
    });
  }

  /// Formatador para CPF
  static TextInputFormatter cpf() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final text = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
      
      if (text.length <= 11) {
        String formatted = text;
        if (text.length >= 4) {
          formatted = '${text.substring(0, 3)}.${text.substring(3)}';
        }
        if (text.length >= 7) {
          formatted = '${text.substring(0, 3)}.${text.substring(3, 6)}.${text.substring(6)}';
        }
        if (text.length >= 10) {
          formatted = '${text.substring(0, 3)}.${text.substring(3, 6)}.${text.substring(6, 9)}-${text.substring(9)}';
        }
        
        return TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
      
      return oldValue;
    });
  }

  /// Formatador para CNPJ
  static TextInputFormatter cnpj() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final text = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
      
      if (text.length <= 14) {
        String formatted = text;
        if (text.length >= 3) {
          formatted = '${text.substring(0, 2)}.${text.substring(2)}';
        }
        if (text.length >= 6) {
          formatted = '${text.substring(0, 2)}.${text.substring(2, 5)}.${text.substring(5)}';
        }
        if (text.length >= 9) {
          formatted = '${text.substring(0, 2)}.${text.substring(2, 5)}.${text.substring(5, 8)}/${text.substring(8)}';
        }
        if (text.length >= 13) {
          formatted = '${text.substring(0, 2)}.${text.substring(2, 5)}.${text.substring(5, 8)}/${text.substring(8, 12)}-${text.substring(12)}';
        }
        
        return TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
      
      return oldValue;
    });
  }
}