import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../providers/auth_provider.dart';
import '../../services/error_manager.dart';

/// Pantalla inicial que verifica si hay una sesión guardada
class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMessage;
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();
    _checkAutoLogin();
  }

  Future<bool> hasRealInternet() async {
    try {
      final result = await InternetAddress.lookup(
        'google.com',
      ).timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _checkAutoLogin() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = null;
    });

    // 1) Conectividad (wifi/mobile)
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = 'No hay conexión a internet';
      });
      return;
    }

    // 2) Internet real (DNS/salida)
    final okInternet = await hasRealInternet();
    if (!okInternet) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = 'Sin acceso a internet';
      });
      return;
    }

    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();

    try {
      // IMPORTANTÍSIMO: pon timeout para que no se quede colgado
      final status = await authProvider.checkAutoLogin().timeout(
        const Duration(seconds: 8),
      );

      if (!mounted) return;

      switch (status) {
        case AuthStatus.success:
          context.go('/home');
          break;
        case AuthStatus.verificationNeeded:
          context.go('/verify-email');
          break;
        default:
          context.go('/login');
          break;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = 'Error al verificar la sesión. Verifica tu conexión.';
      });
    }
  }

  Future<void> _retry() async {
    setState(() => _isRetrying = true);
    try {
      await _checkAutoLogin();
    } finally {
      if (mounted) setState(() => _isRetrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              SizedBox(
                width: 120,
                child: Image.asset(
                  'assets/logos/app/logo.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 24),

              if (_isLoading && !_hasError)
                // Indicador de carga
                const Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Verificando sesión...',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                )
              else if (_hasError)
                // Error y botón de reintentar
                Column(
                  children: [
                    Icon(Icons.wifi_off, size: 64, color: Colors.red.shade400),
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage ?? 'Error de conexión',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Por favor, verifica tu conexión a internet e intenta nuevamente.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _isRetrying ? null : _retry,
                      icon: _isRetrying
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.refresh, color: Colors.white),
                      label: Text(
                        _isRetrying ? 'Reintentando...' : 'Reintentar',
                        style: const TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        context.go('/login');
                      },
                      child: const Text('Ir a inicio de sesión'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
