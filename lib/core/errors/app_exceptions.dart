class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;
  final StackTrace? stackTrace;
  
  const AppException(
    this.message, {
    this.code,
    this.originalError,
    this.stackTrace,
  });
  
  @override
  String toString() {
    return 'AppException: $message${code != null ? ' (Code: $code)' : ''}';
  }
}

class NetworkException extends AppException {
  const NetworkException(
    super.message, {
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

class AuthException extends AppException {
  const AuthException(
    super.message, {
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

class ValidationException extends AppException {
  final Map<String, List<String>>? fieldErrors;
  
  const ValidationException(
    super.message, {
    this.fieldErrors,
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

class DatabaseException extends AppException {
  const DatabaseException(
    super.message, {
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

class SyncException extends AppException {
  const SyncException(
    super.message, {
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

class PermissionException extends AppException {
  const PermissionException(
    super.message, {
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

class FileException extends AppException {
  const FileException(
    super.message, {
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

class BusinessLogicException extends AppException {
  const BusinessLogicException(
    super.message, {
    super.code,
    super.originalError,
    super.stackTrace,
  });
}

// Exception handler utility
class ExceptionHandler {
  static String getDisplayMessage(Exception exception) {
    switch (exception.runtimeType) {
      case NetworkException:
        return 'Erro de conexão. Verifique sua internet e tente novamente.';
      case AuthException:
        return 'Erro de autenticação. Faça login novamente.';
      case ValidationException:
        return 'Dados inválidos. Verifique os campos preenchidos.';
      case DatabaseException:
        return 'Erro no banco de dados. Tente novamente mais tarde.';
      case SyncException:
        return 'Erro de sincronização. Os dados serão sincronizados quando possível.';
      case PermissionException:
        return 'Permissão negada. Verifique as configurações do aplicativo.';
      case FileException:
        return 'Erro ao processar arquivo. Verifique o formato e tente novamente.';
      case BusinessLogicException:
        final businessException = exception as BusinessLogicException;
        return businessException.message;
      case AppException:
        final appException = exception as AppException;
        return appException.message;
      default:
        return 'Ocorreu um erro inesperado. Tente novamente.';
    }
  }
  
  static bool shouldRetry(Exception exception) {
    switch (exception.runtimeType) {
      case NetworkException:
      case SyncException:
        return true;
      case AuthException:
      case ValidationException:
      case PermissionException:
      case BusinessLogicException:
        return false;
      default:
        return false;
    }
  }
  
  static bool shouldShowToUser(Exception exception) {
    switch (exception.runtimeType) {
      case DatabaseException:
        return false; // Log only, don't show technical details
      default:
        return true;
    }
  }
}