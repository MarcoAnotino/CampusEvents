import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Tipos de errores que la aplicación puede manejar
enum ErrorType {
  noInternet,
  timeout,
  serverError,
  unauthorized,
  forbidden,
  notFound,
  invalidCredentials,
  validationError,
  emailAlreadyInUse,
  weakPassword,
  userNotFound,
  userDisabled,
  tooManyRequests,
  unknown,
}

/// Modelo de error de la aplicación
class AppError {
  final ErrorType type;
  final String message;
  final String? actionLabel;
  final VoidCallback? action;
  final bool canRetry;
  final bool autoHide;
  final Duration? autoHideDuration;

  const AppError({
    required this.type,
    required this.message,
    this.actionLabel,
    this.action,
    this.canRetry = false,
    this.autoHide = false,
    this.autoHideDuration,
  });

  /// Crea un error de tipo "Sin Internet"
  factory AppError.noInternet({VoidCallback? onRetry}) {
    return AppError(
      type: ErrorType.noInternet,
      message: 'Sin conexión a internet. Verifica tu red.',
      actionLabel: onRetry != null ? 'Reintentar' : null,
      action: onRetry,
      canRetry: true,
      autoHide: true, // Se oculta automáticamente cuando vuelve la conexión
    );
  }

  /// Crea un error de tipo "Timeout"
  factory AppError.timeout({VoidCallback? onRetry}) {
    return AppError(
      type: ErrorType.timeout,
      message: 'La solicitud tardó demasiado. Intenta de nuevo.',
      actionLabel: onRetry != null ? 'Reintentar' : null,
      action: onRetry,
      canRetry: true,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "Error del servidor"
  factory AppError.serverError({VoidCallback? onRetry}) {
    return AppError(
      type: ErrorType.serverError,
      message: 'Problemas con el servidor. Intenta más tarde.',
      actionLabel: onRetry != null ? 'Reintentar' : null,
      action: onRetry,
      canRetry: true,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "No autorizado"
  factory AppError.unauthorized() {
    return const AppError(
      type: ErrorType.unauthorized,
      message: 'Sesión expirada. Inicia sesión nuevamente.',
      canRetry: false,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "Prohibido"
  factory AppError.forbidden() {
    return const AppError(
      type: ErrorType.forbidden,
      message: 'No tienes permiso para realizar esta acción.',
      canRetry: false,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "No encontrado"
  factory AppError.notFound() {
    return const AppError(
      type: ErrorType.notFound,
      message: 'El recurso solicitado no fue encontrado.',
      canRetry: false,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "Credenciales inválidas"
  factory AppError.invalidCredentials({VoidCallback? onRetry}) {
    return AppError(
      type: ErrorType.invalidCredentials,
      message: 'Correo o contraseña incorrectos.',
      actionLabel: onRetry != null ? 'Reintentar' : null,
      action: onRetry,
      canRetry: true,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "Email ya en uso"
  factory AppError.emailAlreadyInUse() {
    return const AppError(
      type: ErrorType.emailAlreadyInUse,
      message: 'Este correo ya está registrado.',
      canRetry: false,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "Contraseña débil"
  factory AppError.weakPassword() {
    return const AppError(
      type: ErrorType.weakPassword,
      message: 'La contraseña es demasiado débil.',
      canRetry: false,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "Usuario no encontrado"
  factory AppError.userNotFound() {
    return const AppError(
      type: ErrorType.userNotFound,
      message: 'No existe una cuenta con ese correo.',
      canRetry: false,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "Usuario deshabilitado"
  factory AppError.userDisabled() {
    return const AppError(
      type: ErrorType.userDisabled,
      message: 'Esta cuenta ha sido deshabilitada.',
      canRetry: false,
      autoHide: false,
    );
  }

  /// Crea un error de tipo "Demasiadas solicitudes"
  factory AppError.tooManyRequests() {
    return const AppError(
      type: ErrorType.tooManyRequests,
      message: 'Demasiadas solicitudes. Intenta más tarde.',
      canRetry: false,
      autoHide: false,
    );
  }

  /// Crea un error de validación personalizado
  factory AppError.validation(String message) {
    return AppError(
      type: ErrorType.validationError,
      message: message,
      canRetry: false,
      autoHide: false,
    );
  }

  /// Crea un error desconocido
  factory AppError.unknown({VoidCallback? onRetry}) {
    return AppError(
      type: ErrorType.unknown,
      message: 'Algo salió mal. Intenta de nuevo.',
      actionLabel: onRetry != null ? 'Reintentar' : null,
      action: onRetry,
      canRetry: true,
      autoHide: false,
    );
  }

  /// Crea un error personalizado
  factory AppError.custom({
    required String message,
    String? actionLabel,
    VoidCallback? action,
    bool canRetry = false,
    bool autoHide = false,
  }) {
    return AppError(
      type: ErrorType.unknown,
      message: message,
      actionLabel: actionLabel,
      action: action,
      canRetry: canRetry,
      autoHide: autoHide,
    );
  }

  /// Crea un AppError desde una excepción
  factory AppError.fromException(
    dynamic exception, {
    VoidCallback? onRetry,
  }) {
    // Firebase Auth Exceptions
    if (exception is FirebaseAuthException) {
      switch (exception.code) {
        case 'email-already-in-use':
          return AppError.emailAlreadyInUse();
        case 'weak-password':
          return AppError.weakPassword();
        case 'user-not-found':
          return AppError.userNotFound();
        case 'wrong-password':
        case 'invalid-credential':
          return AppError.invalidCredentials(onRetry: onRetry);
        case 'user-disabled':
          return AppError.userDisabled();
        case 'invalid-email':
          return AppError.validation('El correo no tiene un formato válido.');
        case 'too-many-requests':
          return AppError.tooManyRequests();
        case 'network-request-failed':
          return AppError.noInternet(onRetry: onRetry);
        default:
          return AppError.unknown(onRetry: onRetry);
      }
    }

    // Network Exceptions
    if (exception is SocketException) {
      return AppError.noInternet(onRetry: onRetry);
    }

    // Timeout Exceptions
    if (exception.toString().contains('TimeoutException')) {
      return AppError.timeout(onRetry: onRetry);
    }

    // Default
    return AppError.unknown(onRetry: onRetry);
  }

  /// Obtiene el color apropiado para este tipo de error
  Color getColor() {
    switch (type) {
      case ErrorType.noInternet:
      case ErrorType.timeout:
        return Colors.orange;
      case ErrorType.validationError:
      case ErrorType.emailAlreadyInUse:
      case ErrorType.weakPassword:
        return Colors.red.shade300;
      case ErrorType.unauthorized:
      case ErrorType.forbidden:
        return Colors.red.shade700;
      default:
        return Colors.red;
    }
  }

  /// Obtiene el ícono apropiado para este tipo de error
  IconData getIcon() {
    switch (type) {
      case ErrorType.noInternet:
        return Icons.wifi_off;
      case ErrorType.timeout:
        return Icons.access_time;
      case ErrorType.serverError:
        return Icons.cloud_off;
      case ErrorType.unauthorized:
      case ErrorType.forbidden:
        return Icons.lock_outline;
      case ErrorType.notFound:
        return Icons.search_off;
      case ErrorType.validationError:
        return Icons.info_outline;
      default:
        return Icons.error_outline;
    }
  }
}
