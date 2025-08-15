class AppConstants {
  // Navigation
  static const String homeRoute = '/home';
  static const String loginRoute = '/login';
  static const String inventoryRoute = '/inventory';
  static const String salesRoute = '/sales';
  static const String logisticsRoute = '/logistics';
  static const String alertsRoute = '/alerts';
  static const String profileRoute = '/profile';
  
  // Storage Keys
  static const String userTokenKey = 'user_token';
  static const String userIdKey = 'user_id';
  static const String lastSyncKey = 'last_sync';
  static const String offlineModeKey = 'offline_mode';
  static const String themeKey = 'theme_mode';
  
  // API Endpoints
  static const String profilesTable = 'profiles';
  static const String productsTable = 'products';
  static const String ordersTable = 'orders';
  static const String orderItemsTable = 'order_items';
  static const String stockMovementsTable = 'stock_movements';
  static const String alertsTable = 'alerts';
  
  // Pagination
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;
  
  // Validation
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;
  static const int maxNameLength = 100;
  static const int maxDescriptionLength = 500;
  
  // File Upload
  static const int maxFileSize = 5 * 1024 * 1024; // 5MB
  static const List<String> allowedImageTypes = ['jpg', 'jpeg', 'png', 'webp'];
  static const List<String> allowedDocumentTypes = ['pdf', 'doc', 'docx'];
  
  // Timeouts
  static const Duration defaultTimeout = Duration(seconds: 30);
  static const Duration uploadTimeout = Duration(minutes: 5);
  static const Duration syncTimeout = Duration(minutes: 2);
  
  // Cache
  static const Duration defaultCacheDuration = Duration(minutes: 10);
  static const Duration longCacheDuration = Duration(hours: 1);
  
  // Notifications
  static const String lowStockChannelId = 'low_stock';
  static const String orderChannelId = 'orders';
  static const String syncChannelId = 'sync';
  
  // Stock Levels
  static const int criticalStockLevel = 5;
  static const int lowStockLevel = 10;
  static const int optimalStockLevel = 50;
  
  // Order Status
  static const String orderStatusPending = 'pending';
  static const String orderStatusConfirmed = 'confirmed';
  static const String orderStatusShipped = 'shipped';
  static const String orderStatusDelivered = 'delivered';
  static const String orderStatusCancelled = 'cancelled';
  
  // Stock Movement Types
  static const String stockMovementIn = 'in';
  static const String stockMovementOut = 'out';
  static const String stockMovementAdjustment = 'adjustment';
  
  // Alert Types
  static const String alertTypeLowStock = 'low_stock';
  static const String alertTypeCriticalStock = 'critical_stock';
  static const String alertTypeOrderDelay = 'order_delay';
  static const String alertTypeSystemError = 'system_error';
  
  // Error Messages
  static const String genericErrorMessage = 'Ocorreu um erro inesperado. Tente novamente.';
  static const String networkErrorMessage = 'Erro de conexão. Verifique sua internet.';
  static const String authErrorMessage = 'Erro de autenticação. Faça login novamente.';
  static const String validationErrorMessage = 'Dados inválidos. Verifique os campos.';
  
  // Success Messages
  static const String loginSuccessMessage = 'Login realizado com sucesso!';
  static const String logoutSuccessMessage = 'Logout realizado com sucesso!';
  static const String saveSuccessMessage = 'Dados salvos com sucesso!';
  static const String deleteSuccessMessage = 'Item excluído com sucesso!';
  static const String syncSuccessMessage = 'Sincronização concluída!';
}