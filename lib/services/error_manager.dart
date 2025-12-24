import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/app_error.dart';

/// Servicio centralizado para el manejo de errores y estados de la aplicación
class ErrorManager extends ChangeNotifier {
  // Errores específicos por pantalla (screen-scoped)
  final Map<String, AppError?> _screenErrors = {};

  // Error global (visible en toda la app)
  AppError? _globalError;

  // Monitoreo de conectividad
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _debounceTimer;
  bool _isNetworkAvailable = true;

  // Duración del debounce para cambios de red
  static const Duration _debounceDuration = Duration(milliseconds: 1500);

  ErrorManager() {
    _initConnectivityMonitoring();
  }

  /// Inicializa el monitoreo de conectividad
  void _initConnectivityMonitoring() {
    // Verificar estado inicial
    _connectivity.checkConnectivity().then((results) {
      _updateNetworkStatus(results);
    });

    // Escuchar cambios
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        // Cancelar timer anterior si existe
        _debounceTimer?.cancel();

        // Crear nuevo timer con debounce
        _debounceTimer = Timer(_debounceDuration, () {
          _updateNetworkStatus(results);
        });
      },
    );
  }

  /// Actualiza el estado de la red y maneja auto-hide de errores
  void _updateNetworkStatus(List<ConnectivityResult> results) {
    final wasAvailable = _isNetworkAvailable;
    _isNetworkAvailable = results.isNotEmpty && 
        !results.every((result) => result == ConnectivityResult.none);

    // Si la red vuelve, auto-hide errores de tipo noInternet
    if (!wasAvailable && _isNetworkAvailable) {
      _autoHideNetworkErrors();
    }

    notifyListeners();
  }

  /// Oculta automáticamente los errores relacionados con red
  void _autoHideNetworkErrors() {
    bool hasChanges = false;

    // Limpiar error global si es de red
    if (_globalError?.type == ErrorType.noInternet && _globalError!.autoHide) {
      _globalError = null;
      hasChanges = true;
    }

    // Limpiar errores de pantalla que sean de red
    _screenErrors.removeWhere((key, error) {
      if (error?.type == ErrorType.noInternet && error!.autoHide) {
        hasChanges = true;
        return true;
      }
      return false;
    });

    if (hasChanges) {
      notifyListeners();
    }
  }

  /// Indica si hay conexión a internet disponible
  bool get isNetworkAvailable => _isNetworkAvailable;

  /// Obtiene el error global
  AppError? get globalError => _globalError;

  /// Obtiene el error de una pantalla específica
  AppError? getScreenError(String screenId) => _screenErrors[screenId];

  /// Muestra un error
  /// 
  /// [error] El error a mostrar
  /// [screenId] ID de la pantalla (para errores específicos de pantalla)
  /// [isGlobal] Si es true, el error se mostrará en toda la app
  void showError(
    AppError error, {
    String? screenId,
    bool isGlobal = false,
  }) {
    if (isGlobal) {
      _globalError = error;
    } else if (screenId != null) {
      _screenErrors[screenId] = error;
    } else {
      // Si no se especifica ni screenId ni isGlobal, usar global por defecto
      _globalError = error;
    }

    notifyListeners();
  }

  /// Limpia un error específico
  /// 
  /// [screenId] ID de la pantalla cuyo error se quiere limpiar.
  ///            Si es null, limpia el error global.
  void clearError({String? screenId}) {
    if (screenId != null) {
      if (_screenErrors.containsKey(screenId)) {
        _screenErrors.remove(screenId);
        notifyListeners();
      }
    } else {
      if (_globalError != null) {
        _globalError = null;
        notifyListeners();
      }
    }
  }

  /// Limpia todos los errores de pantalla (útil en navegación)
  void clearAllScreenErrors() {
    if (_screenErrors.isNotEmpty) {
      _screenErrors.clear();
      notifyListeners();
    }
  }

  /// Limpia todos los errores (globales y de pantalla)
  void clearAllErrors() {
    bool hasChanges = false;

    if (_globalError != null) {
      _globalError = null;
      hasChanges = true;
    }

    if (_screenErrors.isNotEmpty) {
      _screenErrors.clear();
      hasChanges = true;
    }

    if (hasChanges) {
      notifyListeners();
    }
  }

  /// Verifica si hay algún error activo
  bool get hasError => _globalError != null || _screenErrors.values.any((e) => e != null);

  /// Verifica si una pantalla específica tiene un error
  bool hasScreenError(String screenId) => _screenErrors[screenId] != null;

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _debounceTimer?.cancel();
    super.dispose();
  }
}
