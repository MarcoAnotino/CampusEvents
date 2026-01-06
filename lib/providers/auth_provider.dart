import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/email_verification_service.dart';
import '../services/storage_service.dart';
import '../services/error_manager.dart';
import '../models/user_model.dart';
import '../models/app_error.dart';
import '../utils/institution_utils.dart';
import '../config/timeout_config.dart';

enum AuthStatus {
  success,
  verificationNeeded,
  pendingApproval,
  rejected,
  error,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  // ... (deps)
  final NotificationService _notificationService = NotificationService();
  final EmailVerificationService _emailVerificationService =
      EmailVerificationService();
  final StorageService _storageService = StorageService();
  final ErrorManager _errorManager;

  // Instancias de Firebase
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AppUser? _currentUser;
  bool _isLoading = false;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  // Constructor con ErrorManager inyectado
  AuthProvider(this._errorManager);

  // ========= Helpers internos =========
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _showError(AppError error, {required String screenId}) {
    _errorManager.showError(error, screenId: screenId);
  }

  // =========================
  // Registro
  // =========================
  Future<bool> register({
    required String email,
    required String password,
    required String nombre,
    required String rol,
    String? institucion,
    String? escuela, // Required for organizers
  }) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'register');

    try {
      // Validación de correo institucional
      if (!isInstitutionalEmail(email)) {
        _showError(
          AppError.validation(
            'Solo se permiten correos institucionales UNAM, IPN o UAM.',
          ),
          screenId: 'register',
        );
        _setLoading(false);
        return false;
      }

      final detectedInst = detectInstitution(email);
      final createdAt = DateTime.now();

      // Crear usuario en Firebase Auth con timeout
      final cred = await _firebaseAuth
          .createUserWithEmailAndPassword(email: email, password: password)
          .timeout(
            TimeoutConfig.authTimeout,
            onTimeout: () {
              throw TimeoutException(TimeoutConfig.authTimeoutMessage);
            },
          );

      // Documento para Firestore
      // Organizadores requieren aprobación
      final isOrganizer = rol == 'organizador';

      final userDoc = {
        'uid': cred.user!.uid,
        'email': email,
        'nombre': nombre,
        'rol': rol,
        'institucion': detectedInst,
        'escuela': isOrganizer ? escuela : null,
        'intereses': <String>[],
        'foto': null,
        'emailVerified': false,
        'approvalStatus': isOrganizer ? 'pending' : null,
        'createdAt': Timestamp.fromDate(createdAt),
      };

      // Guardar en colección users con timeout
      await _firestore
          .collection('users')
          .doc(cred.user!.uid)
          .set(userDoc)
          .timeout(
            TimeoutConfig.authTimeout,
            onTimeout: () {
              throw TimeoutException(TimeoutConfig.authTimeoutMessage);
            },
          );

      _currentUser = AppUser.fromJson(userDoc);

      // Enviar código de verificación con timeout
      await _emailVerificationService
          .sendVerificationCode(
            uid: cred.user!.uid,
            email: email,
            userName: nombre,
          )
          .timeout(
            TimeoutConfig.authTimeout,
            onTimeout: () {
              throw TimeoutException(TimeoutConfig.authTimeoutMessage);
            },
          );

      _setLoading(false);
      return true;
    } on TimeoutException catch (e) {
      _showError(
        AppError.custom(
          message: e.message ?? TimeoutConfig.authTimeoutMessage,
          actionLabel: 'Reintentar',
          action: () {
            register(
              email: email,
              password: password,
              nombre: nombre,
              rol: rol,
              institucion: institucion,
              escuela: escuela,
            );
          },
          canRetry: true,
        ),
        screenId: 'register',
      );
      _setLoading(false);
      return false;
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            register(
              email: email,
              password: password,
              nombre: nombre,
              rol: rol,
              institucion: institucion,
              escuela: escuela,
            );
          },
        ),
        screenId: 'register',
      );
      _setLoading(false);
      return false;
    }
  }

  // =========================
  // Login
  // =========================
  Future<AuthStatus> login(
    String email,
    String password, {
    bool rememberMe = false,
  }) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'login');

    try {
      // Aplicar timeout a la operación de login
      final user = await _authService
          .login(email, password)
          .timeout(
            TimeoutConfig.authTimeout,
            onTimeout: () {
              throw TimeoutException(TimeoutConfig.authTimeoutMessage);
            },
          );

      // 1. Verificar si el correo ha sido verificado
      if (!user.emailVerified) {
        // Asignamos current user para tener el UID disponible en la pantalla de verificación
        _currentUser = user;
        _setLoading(false);
        // Retornamos status especial para que la UI redirija
        return AuthStatus.verificationNeeded;
      }

      // 2. Verificar si es organizador pendiente de aprobación
      if (user.rol == 'organizador') {
        if (user.approvalStatus == 'pending') {
          _showError(
            AppError.validation(
              'Tu cuenta está pendiente de aprobación por el administrador de tu escuela.',
            ),
            screenId: 'login',
          );
          await _authService.logout();
          _setLoading(false);
          return AuthStatus.pendingApproval;
        } else if (user.approvalStatus == 'rejected') {
          _showError(
            AppError.validation(
              'Tu solicitud de organizador fue rechazada. Contacta al administrador para más información.',
            ),
            screenId: 'login',
          );
          await _authService.logout();
          _setLoading(false);
          return AuthStatus.rejected;
        }
      }

      _currentUser = user;

      // Inicializar y guardar token FCM
      await _notificationService.initialize();
      await _notificationService.initializeDefaultPreferences();

      // Guardar preferencia de "Recordarme"
      await _storageService.setRememberMe(rememberMe);

      _setLoading(false);
      return AuthStatus.success;
    } on TimeoutException catch (e) {
      _showError(
        AppError.custom(
          message: e.message ?? TimeoutConfig.authTimeoutMessage,
          actionLabel: 'Reintentar',
          action: () {
            login(email, password, rememberMe: rememberMe);
          },
          canRetry: true,
        ),
        screenId: 'login',
      );
      _setLoading(false);
      return AuthStatus.error;
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            login(email, password, rememberMe: rememberMe);
          },
        ),
        screenId: 'login',
      );
      _setLoading(false);
      return AuthStatus.error;
    }
  }

  // =========================
  // Auto-Login (Remember Me)
  // =========================
  /// Verifica si hay una sesión guardada y la restaura
  Future<AuthStatus> checkAutoLogin() async {
    try {
      // Verificar si el usuario tiene "Recordarme" activado
      final rememberMe = await _storageService.getRememberMe();
      if (!rememberMe) {
        return AuthStatus.error; // Treat as no session -> go to login
      }

      // Verificar si Firebase Auth tiene una sesión activa
      final currentFirebaseUser = _firebaseAuth.currentUser;
      if (currentFirebaseUser == null) {
        // No hay sesión de Firebase, limpiar preferencia
        await _storageService.clearRememberMe();
        return AuthStatus.error;
      }

      // Cargar datos del usuario desde Firestore
      final userDoc = await _firestore
          .collection('users')
          .doc(currentFirebaseUser.uid)
          .get();

      if (!userDoc.exists) {
        // El documento no existe, limpiar sesión
        await _firebaseAuth.signOut();
        await _storageService.clearRememberMe();
        return AuthStatus.error;
      }

      // Restaurar el usuario en el provider
      final user = AppUser.fromJson(userDoc.data() as Map<String, dynamic>);
      _currentUser = user;

      // Check Verification
      if (!user.emailVerified) {
        // Return verification needed status
        return AuthStatus.verificationNeeded;
      }

      // Inicializar notificaciones y guardar token FCM
      await _notificationService.initialize();
      await _notificationService.initializeDefaultPreferences();

      notifyListeners();

      return AuthStatus.success;
    } catch (e) {
      // En caso de error, limpiamos la preferencia y retornamos false
      await _storageService.clearRememberMe();
      return AuthStatus.error;
    }
  }

  // =========================
  // Logout
  // =========================
  Future<void> logout() async {
    _setLoading(true);

    // Remover token FCM antes de cerrar sesión
    await _notificationService.removeCurrentToken();

    await _authService.logout();
    _currentUser = null;

    // Limpiar preferencia de "Recordarme"
    await _storageService.clearRememberMe();

    _setLoading(false);
    notifyListeners();
  }

  // =========================
  // Reset password
  // =========================
  Future<bool> resetPassword(String email) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'forgot_password');

    try {
      await _authService.resetPassword(email);
      _setLoading(false);
      return true;
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            resetPassword(email);
          },
        ),
        screenId: 'forgot_password',
      );
      _setLoading(false);
      return false;
    }
  }

  // =========================
  // Actualizar escuela del usuario
  // =========================
  Future<void> updateUserSchool(String escuela) async {
    if (_currentUser == null) return;

    await _firestore.collection('users').doc(_currentUser!.uid).update({
      'escuela': escuela,
    });

    _currentUser = _currentUser!.copyWith(escuela: escuela);
    notifyListeners();
  }

  // =========================
  // Actualizar perfil (nombre, foto, intereses)
  // =========================
  Future<bool> updateUserProfile({
    required String nombre,
    String? foto,
    List<String>? intereses,
  }) async {
    if (_currentUser == null) return false;

    _setLoading(true);
    _errorManager.clearError(screenId: 'edit_profile');

    try {
      await _authService.updateProfile(
        uid: _currentUser!.uid,
        nombre: nombre,
        foto: foto,
        intereses: intereses,
      );

      _currentUser = _currentUser!.copyWith(
        nombre: nombre,
        foto: foto ?? _currentUser!.foto,
        intereses: intereses ?? _currentUser!.intereses,
      );

      _setLoading(false);
      return true;
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            updateUserProfile(nombre: nombre, foto: foto, intereses: intereses);
          },
        ),
        screenId: 'edit_profile',
      );
      _setLoading(false);
      return false;
    }
  }

  // =========================
  // Verificación de Email
  // =========================

  /// Verifica el código OTP ingresado por el usuario
  Future<Map<String, dynamic>> verifyEmailCode(String code) async {
    if (_currentUser == null) {
      return {'success': false, 'message': 'No hay usuario autenticado'};
    }

    _setLoading(true);
    _errorManager.clearError(screenId: 'verify_email');

    final result = await _emailVerificationService.verifyCode(
      uid: _currentUser!.uid,
      code: code.trim(),
    );

    if (result['success'] == true) {
      // Actualizar el estado local del usuario
      _currentUser = _currentUser!.copyWith(emailVerified: true);
    } else {
      _showError(
        AppError.validation(result['message'] as String),
        screenId: 'verify_email',
      );
    }

    _setLoading(false);
    return result;
  }

  /// Reenvía el código de verificación
  Future<Map<String, dynamic>> resendVerificationCode() async {
    if (_currentUser == null) {
      return {'success': false, 'message': 'No hay usuario autenticado'};
    }

    _setLoading(true);
    _errorManager.clearError(screenId: 'verify_email');

    final result = await _emailVerificationService.resendVerificationCode(
      uid: _currentUser!.uid,
      email: _currentUser!.email,
      userName: _currentUser!.nombre,
    );

    _setLoading(false);

    if (result['success'] != true) {
      _showError(
        AppError.custom(message: result['message'] as String),
        screenId: 'verify_email',
      );
    }

    return result;
  }

  // =========================
  // Gestión de Organizadores (Admin)
  // =========================

  /// Obtiene organizadores pendientes de aprobación para la institución/escuela del admin
  Future<List<AppUser>> fetchPendingOrganizers({
    required String? institucion,
    String? escuela,
  }) async {
    try {
      Query query = _firestore
          .collection('users')
          .where('rol', isEqualTo: 'organizador')
          .where('approvalStatus', isEqualTo: 'pending');

      if (institucion != null) {
        query = query.where('institucion', isEqualTo: institucion);
      }

      // Si el admin tiene escuela específica, filtrar por ella
      if (escuela != null) {
        query = query.where('escuela', isEqualTo: escuela);
      }

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => AppUser.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Aprueba un organizador
  Future<bool> approveOrganizer(String organizerId) async {
    try {
      await _firestore.collection('users').doc(organizerId).update({
        'approvalStatus': 'approved',
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Rechaza un organizador
  Future<bool> rejectOrganizer(String organizerId, {String? motivo}) async {
    try {
      await _firestore.collection('users').doc(organizerId).update({
        'approvalStatus': 'rejected',
        if (motivo != null) 'rejectionReason': motivo,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Obtiene información de un usuario por su ID (para mostrar organizador al admin)
  Future<Map<String, dynamic>?> getUserById(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Obtiene todos los organizadores aprobados de una institución/escuela
  Future<List<Map<String, dynamic>>> getApprovedOrganizers({
    String? institucion,
    String? escuela,
  }) async {
    try {
      Query query = _firestore
          .collection('users')
          .where('rol', isEqualTo: 'organizador')
          .where('approvalStatus', isEqualTo: 'approved');

      // Filtrar por institución si está definida
      if (institucion != null && institucion.isNotEmpty) {
        query = query.where('institucion', isEqualTo: institucion);
      }

      // Filtrar por escuela si está definida
      if (escuela != null && escuela.isNotEmpty) {
        query = query.where('escuela', isEqualTo: escuela);
      }

      final snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['uid'] = doc.id; // Agregar el UID al mapa
        return data;
      }).toList();
    } catch (e) {
      print('Error al obtener organizadores aprobados: $e');
      throw Exception('Error al cargar organizadores aprobados');
    }
  }
}
