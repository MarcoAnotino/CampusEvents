/// Configuración centralizada de timeouts para la aplicación
class TimeoutConfig {
  /// Timeout para operaciones de autenticación (login, registro)
  static const Duration authTimeout = Duration(seconds: 15);
  
  /// Timeout para operaciones de base de datos
  static const Duration databaseTimeout = Duration(seconds: 20);
  
  /// Timeout para operaciones de almacenamiento (subida de imágenes)
  static const Duration storageTimeout = Duration(seconds: 30);
  
  /// Timeout para operaciones generales
  static const Duration defaultTimeout = Duration(seconds: 10);
  
  /// Mensajes de error para timeouts
  static const String authTimeoutMessage = 
      'La operación está tardando más de lo esperado. Por favor, verifica tu conexión a internet e intenta nuevamente.';
  
  static const String databaseTimeoutMessage = 
      'No se pudo conectar con el servidor. Por favor, verifica tu conexión e intenta nuevamente.';
  
  static const String storageTimeoutMessage = 
      'La carga del archivo está tardando demasiado. Verifica tu conexión e intenta nuevamente.';
}
