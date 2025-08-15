import 'package:flutter/material.dart';

/// Classe utilitária para validações de formulário
class FormValidators {
  /// Valida se o campo não está vazio
  static String? required(String? value, {String? fieldName}) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'Este campo'} é obrigatório';
    }
    return null;
  }

  /// Valida formato de email
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email é obrigatório';
    }
    
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Digite um email válido';
    }
    
    return null;
  }

  /// Valida comprimento mínimo
  static String? minLength(String? value, int minLength, {String? fieldName}) {
    if (value == null || value.isEmpty) {
      return '${fieldName ?? 'Este campo'} é obrigatório';
    }
    
    if (value.length < minLength) {
      return '${fieldName ?? 'Este campo'} deve ter pelo menos $minLength caracteres';
    }
    
    return null;
  }

  /// Valida comprimento máximo
  static String? maxLength(String? value, int maxLength, {String? fieldName}) {
    if (value != null && value.length > maxLength) {
      return '${fieldName ?? 'Este campo'} deve ter no máximo $maxLength caracteres';
    }
    
    return null;
  }

  /// Valida senha com critérios específicos
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Senha é obrigatória';
    }
    
    if (value.length < 8) {
      return 'Senha deve ter pelo menos 8 caracteres';
    }
    
    // Verifica se tem pelo menos uma letra maiúscula
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Senha deve conter pelo menos uma letra maiúscula';
    }
    
    // Verifica se tem pelo menos uma letra minúscula
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Senha deve conter pelo menos uma letra minúscula';
    }
    
    // Verifica se tem pelo menos um número
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Senha deve conter pelo menos um número';
    }
    
    return null;
  }

  /// Valida confirmação de senha
  static String? confirmPassword(String? value, String? originalPassword) {
    if (value == null || value.isEmpty) {
      return 'Confirmação de senha é obrigatória';
    }
    
    if (value != originalPassword) {
      return 'Senhas não coincidem';
    }
    
    return null;
  }

  /// Valida nome (apenas letras e espaços)
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nome é obrigatório';
    }
    
    if (value.trim().length < 2) {
      return 'Nome deve ter pelo menos 2 caracteres';
    }
    
    if (value.trim().length > 50) {
      return 'Nome deve ter no máximo 50 caracteres';
    }
    
    // Verifica se contém apenas letras, espaços e acentos
    if (!RegExp(r'^[a-zA-ZÀ-ÿ\s]+$').hasMatch(value.trim())) {
      return 'Nome deve conter apenas letras';
    }
    
    return null;
  }

  /// Valida número de telefone brasileiro
  static String? phoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Campo opcional
    }
    
    // Remove caracteres não numéricos
    final numbersOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    
    // Verifica se tem 10 ou 11 dígitos (com DDD)
    if (numbersOnly.length < 10 || numbersOnly.length > 11) {
      return 'Digite um número de telefone válido';
    }
    
    return null;
  }

  /// Valida CPF brasileiro
  static String? cpf(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Campo opcional
    }
    
    // Remove caracteres não numéricos
    final numbersOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (numbersOnly.length != 11) {
      return 'CPF deve ter 11 dígitos';
    }
    
    // Verifica se todos os dígitos são iguais
    if (RegExp(r'^(\d)\1*$').hasMatch(numbersOnly)) {
      return 'CPF inválido';
    }
    
    // Validação dos dígitos verificadores
    if (!_isValidCPF(numbersOnly)) {
      return 'CPF inválido';
    }
    
    return null;
  }

  /// Valida CNPJ brasileiro
  static String? cnpj(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Campo opcional
    }
    
    // Remove caracteres não numéricos
    final numbersOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (numbersOnly.length != 14) {
      return 'CNPJ deve ter 14 dígitos';
    }
    
    // Verifica se todos os dígitos são iguais
    if (RegExp(r'^(\d)\1*$').hasMatch(numbersOnly)) {
      return 'CNPJ inválido';
    }
    
    // Validação dos dígitos verificadores
    if (!_isValidCNPJ(numbersOnly)) {
      return 'CNPJ inválido';
    }
    
    return null;
  }

  /// Combina múltiplos validadores
  static String? combine(List<String? Function()> validators) {
    for (final validator in validators) {
      final result = validator();
      if (result != null) {
        return result;
      }
    }
    return null;
  }

  /// Validação customizada com função
  static String? custom(String? value, bool Function(String?) validator, String errorMessage) {
    if (!validator(value)) {
      return errorMessage;
    }
    return null;
  }

  // Métodos auxiliares privados
  static bool _isValidCPF(String cpf) {
    // Cálculo do primeiro dígito verificador
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += int.parse(cpf[i]) * (10 - i);
    }
    int firstDigit = 11 - (sum % 11);
    if (firstDigit >= 10) firstDigit = 0;
    
    if (int.parse(cpf[9]) != firstDigit) return false;
    
    // Cálculo do segundo dígito verificador
    sum = 0;
    for (int i = 0; i < 10; i++) {
      sum += int.parse(cpf[i]) * (11 - i);
    }
    int secondDigit = 11 - (sum % 11);
    if (secondDigit >= 10) secondDigit = 0;
    
    return int.parse(cpf[10]) == secondDigit;
  }

  static bool _isValidCNPJ(String cnpj) {
    // Pesos para o primeiro dígito
    final weights1 = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    // Pesos para o segundo dígito
    final weights2 = [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    
    // Cálculo do primeiro dígito verificador
    int sum = 0;
    for (int i = 0; i < 12; i++) {
      sum += int.parse(cnpj[i]) * weights1[i];
    }
    int firstDigit = sum % 11;
    firstDigit = firstDigit < 2 ? 0 : 11 - firstDigit;
    
    if (int.parse(cnpj[12]) != firstDigit) return false;
    
    // Cálculo do segundo dígito verificador
    sum = 0;
    for (int i = 0; i < 13; i++) {
      sum += int.parse(cnpj[i]) * weights2[i];
    }
    int secondDigit = sum % 11;
    secondDigit = secondDigit < 2 ? 0 : 11 - secondDigit;
    
    return int.parse(cnpj[13]) == secondDigit;
  }
}

/// Widget de campo de texto com validação integrada
class ValidatedTextFormField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final String? hintText;
  final List<String? Function(String?)> validators;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final int? maxLines;
  final int? maxLength;
  final void Function(String)? onChanged;
  final void Function()? onTap;
  final bool readOnly;
  final TextCapitalization textCapitalization;

  const ValidatedTextFormField({
    super.key,
    required this.controller,
    required this.labelText,
    this.hintText,
    this.validators = const [],
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
    this.prefixIcon,
    this.maxLines = 1,
    this.maxLength,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: maxLines,
      maxLength: maxLength,
      onChanged: onChanged,
      onTap: onTap,
      readOnly: readOnly,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        suffixIcon: suffixIcon,
        prefixIcon: prefixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: Colors.grey.shade300,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: Colors.blue,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2,
          ),
        ),
      ),
      validator: (value) {
        return FormValidators.combine(
          validators.map((validator) => () => validator(value)).toList(),
        );
      },
    );
  }
}