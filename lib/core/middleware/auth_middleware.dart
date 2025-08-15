import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../services/security_service.dart';
import '../errors/app_exceptions.dart';
import '../../features/auth/presentation/pages/login_page.dart';

/// Middleware de autenticação para proteger rotas sensíveis
/// Implementa verificações de segurança e autorização
class AuthMiddleware {
  static AuthMiddleware? _instance;
  static AuthMiddleware get instance => _instance ??= AuthMiddleware._();
  
  AuthMiddleware._();

  final SupabaseService _supabaseService = SupabaseService.instance;
  final SecurityService _securityService = SecurityService.instance;

  /// Verifica se o usuário está autenticado
  bool get isAuthenticated => _supabaseService.isAuthenticated;

  /// Obtém o usuário atual
  get currentUser => _supabaseService.currentUser;

  /// Obtém o ID do usuário atual
  String? get currentUserId => _supabaseService.currentUserId;

  /// Middleware para verificar autenticação
  Widget requireAuth({
    required Widget child,
    Widget? fallback,
    VoidCallback? onUnauthorized,
  }) {
    return AuthGuard(
      child: child,
      fallback: fallback,
      onUnauthorized: onUnauthorized,
    );
  }

  /// Middleware para verificar permissões específicas
  Widget requirePermission({
    required Widget child,
    required List<String> permissions,
    Widget? fallback,
    VoidCallback? onUnauthorized,
  }) {
    return PermissionGuard(
      permissions: permissions,
      child: child,
      fallback: fallback,
      onUnauthorized: onUnauthorized,
    );
  }

  /// Middleware para verificar roles específicas
  Widget requireRole({
    required Widget child,
    required List<UserRole> roles,
    Widget? fallback,
    VoidCallback? onUnauthorized,
  }) {
    return RoleGuard(
      roles: roles,
      child: child,
      fallback: fallback,
      onUnauthorized: onUnauthorized,
    );
  }

  /// Verifica se o usuário tem uma permissão específica
  Future<bool> hasPermission(String permission) async {
    if (!isAuthenticated) return false;
    
    try {
      final userProfile = await _supabaseService.getUserProfile(currentUserId!);
      final userPermissions = List<String>.from(userProfile['permissions'] ?? []);
      
      return userPermissions.contains(permission) || userPermissions.contains('*');
    } catch (e) {
      _securityService.logSecurityEvent(
        SecurityEventType.permissionDenied,
        'Error checking permission $permission: $e',
        currentUserId,
      );
      return false;
    }
  }

  /// Verifica se o usuário tem uma role específica
  Future<bool> hasRole(UserRole role) async {
    if (!isAuthenticated) return false;
    
    try {
      final userProfile = await _supabaseService.getUserProfile(currentUserId!);
      final userRole = UserRole.fromString(userProfile['role'] ?? 'user');
      
      // Admin tem acesso a tudo
      if (userRole == UserRole.admin) return true;
      
      // Verifica role específica
      return userRole == role;
    } catch (e) {
      _securityService.logSecurityEvent(
        SecurityEventType.permissionDenied,
        'Error checking role $role: $e',
        currentUserId,
      );
      return false;
    }
  }

  /// Verifica se o usuário pode acessar um recurso específico
  Future<bool> canAccessResource(String resourceId, String action) async {
    if (!isAuthenticated) return false;
    
    try {
      // Verifica se é o próprio usuário
      if (resourceId == currentUserId) return true;
      
      // Verifica permissões específicas
      final hasGeneralPermission = await hasPermission('$action:*');
      if (hasGeneralPermission) return true;
      
      final hasSpecificPermission = await hasPermission('$action:$resourceId');
      if (hasSpecificPermission) return true;
      
      // Verifica se é admin
      final isAdmin = await hasRole(UserRole.admin);
      if (isAdmin) return true;
      
      return false;
    } catch (e) {
      _securityService.logSecurityEvent(
        SecurityEventType.dataAccess,
        'Access denied to resource $resourceId for action $action: $e',
        currentUserId,
      );
      return false;
    }
  }

  /// Força logout e limpa dados sensíveis
  Future<void> forceLogout([String? reason]) async {
    try {
      _securityService.logSecurityEvent(
        SecurityEventType.loginFailure,
        'Force logout: ${reason ?? "Unknown reason"}',
        currentUserId,
      );
      
      await _supabaseService.signOut();
      _securityService.clearSensitiveData();
    } catch (e) {
      // Log error but continue with logout
      debugPrint('Error during force logout: $e');
    }
  }

  /// Valida sessão do usuário
  Future<bool> validateSession() async {
    if (!isAuthenticated) return false;
    
    try {
      // Verifica se o token ainda é válido
      final session = _supabaseService.client.auth.currentSession;
      if (session == null) return false;
      
      // Verifica se o token não expirou
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (session.expiresAt != null && session.expiresAt! <= now) {
        await forceLogout('Session expired');
        return false;
      }
      
      return true;
    } catch (e) {
      await forceLogout('Session validation error');
      return false;
    }
  }
}

/// Widget guard para verificar autenticação
class AuthGuard extends StatefulWidget {
  final Widget child;
  final Widget? fallback;
  final VoidCallback? onUnauthorized;

  const AuthGuard({
    super.key,
    required this.child,
    this.fallback,
    this.onUnauthorized,
  });

  @override
  State<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends State<AuthGuard> {
  final AuthMiddleware _authMiddleware = AuthMiddleware.instance;
  bool _isChecking = true;
  bool _isAuthorized = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final isValid = await _authMiddleware.validateSession();
    
    if (mounted) {
      setState(() {
        _isAuthorized = isValid;
        _isChecking = false;
      });
      
      if (!isValid && widget.onUnauthorized != null) {
        widget.onUnauthorized!();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    if (_isAuthorized) {
      return widget.child;
    }
    
    return widget.fallback ?? const LoginPage();
  }
}

/// Widget guard para verificar permissões
class PermissionGuard extends StatefulWidget {
  final Widget child;
  final List<String> permissions;
  final Widget? fallback;
  final VoidCallback? onUnauthorized;

  const PermissionGuard({
    super.key,
    required this.child,
    required this.permissions,
    this.fallback,
    this.onUnauthorized,
  });

  @override
  State<PermissionGuard> createState() => _PermissionGuardState();
}

class _PermissionGuardState extends State<PermissionGuard> {
  final AuthMiddleware _authMiddleware = AuthMiddleware.instance;
  bool _isChecking = true;
  bool _hasPermission = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    if (!_authMiddleware.isAuthenticated) {
      if (mounted) {
        setState(() {
          _hasPermission = false;
          _isChecking = false;
        });
      }
      return;
    }
    
    bool hasAllPermissions = true;
    
    for (final permission in widget.permissions) {
      final hasPermission = await _authMiddleware.hasPermission(permission);
      if (!hasPermission) {
        hasAllPermissions = false;
        break;
      }
    }
    
    if (mounted) {
      setState(() {
        _hasPermission = hasAllPermissions;
        _isChecking = false;
      });
      
      if (!hasAllPermissions && widget.onUnauthorized != null) {
        widget.onUnauthorized!();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    if (_hasPermission) {
      return widget.child;
    }
    
    return widget.fallback ?? _buildUnauthorizedWidget();
  }

  Widget _buildUnauthorizedWidget() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lock_outline,
            size: 64,
            color: Colors.grey,
          ),
          SizedBox(height: 16),
          Text(
            'Acesso Negado',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Você não tem permissão para acessar este recurso.',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Widget guard para verificar roles
class RoleGuard extends StatefulWidget {
  final Widget child;
  final List<UserRole> roles;
  final Widget? fallback;
  final VoidCallback? onUnauthorized;

  const RoleGuard({
    super.key,
    required this.child,
    required this.roles,
    this.fallback,
    this.onUnauthorized,
  });

  @override
  State<RoleGuard> createState() => _RoleGuardState();
}

class _RoleGuardState extends State<RoleGuard> {
  final AuthMiddleware _authMiddleware = AuthMiddleware.instance;
  bool _isChecking = true;
  bool _hasRole = false;

  @override
  void initState() {
    super.initState();
    _checkRoles();
  }

  Future<void> _checkRoles() async {
    if (!_authMiddleware.isAuthenticated) {
      if (mounted) {
        setState(() {
          _hasRole = false;
          _isChecking = false;
        });
      }
      return;
    }
    
    bool hasAnyRole = false;
    
    for (final role in widget.roles) {
      final hasRole = await _authMiddleware.hasRole(role);
      if (hasRole) {
        hasAnyRole = true;
        break;
      }
    }
    
    if (mounted) {
      setState(() {
        _hasRole = hasAnyRole;
        _isChecking = false;
      });
      
      if (!hasAnyRole && widget.onUnauthorized != null) {
        widget.onUnauthorized!();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    if (_hasRole) {
      return widget.child;
    }
    
    return widget.fallback ?? _buildUnauthorizedWidget();
  }

  Widget _buildUnauthorizedWidget() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.admin_panel_settings_outlined,
            size: 64,
            color: Colors.grey,
          ),
          SizedBox(height: 16),
          Text(
            'Acesso Restrito',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Você não tem o nível de acesso necessário.',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Enum para roles de usuário
enum UserRole {
  user,
  moderator,
  admin,
  superAdmin,
}

/// Extensão para UserRole
extension UserRoleExtension on UserRole {
  String get value {
    switch (this) {
      case UserRole.user:
        return 'user';
      case UserRole.moderator:
        return 'moderator';
      case UserRole.admin:
        return 'admin';
      case UserRole.superAdmin:
        return 'super_admin';
    }
  }
  
  String get displayName {
    switch (this) {
      case UserRole.user:
        return 'Usuário';
      case UserRole.moderator:
        return 'Moderador';
      case UserRole.admin:
        return 'Administrador';
      case UserRole.superAdmin:
        return 'Super Administrador';
    }
  }
  
  static UserRole fromString(String value) {
    switch (value.toLowerCase()) {
      case 'moderator':
        return UserRole.moderator;
      case 'admin':
        return UserRole.admin;
      case 'super_admin':
        return UserRole.superAdmin;
      default:
        return UserRole.user;
    }
  }
  
  List<String> get defaultPermissions {
    switch (this) {
      case UserRole.user:
        return ['read:own', 'update:own'];
      case UserRole.moderator:
        return ['read:*', 'update:*', 'create:*'];
      case UserRole.admin:
        return ['*'];
      case UserRole.superAdmin:
        return ['*'];
    }
  }
}