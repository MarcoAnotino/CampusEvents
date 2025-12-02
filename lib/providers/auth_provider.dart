import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../models/user_model.dart'; // AppUser
import '../utils/institution_utils.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final NotificationService _notificationService = NotificationService();

  // Instancias de Firebase
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AppUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;

  // ========= Helpers internos =========
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    _setError(null);
  }

  // =========================
  // Registro
  // =========================
  Future<bool> register({
    required String email,
    required String password,
    required String nombre,
    required String rol,
    String? institucion, // opcional; se recalcula igual
  }) async {
    _setLoading(true);
    clearError();

    try {
      // Validación de correo institucional
      if (!isInstitutionalEmail(email)) {
        _setError('Solo se permiten correos institucionales UNAM, IPN o UAM.');
        _setLoading(false);
        return false;
      }

      final detectedInst = detectInstitution(email);
      final createdAt = DateTime.now();

      // Crear usuario en Firebase Auth
      final cred = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Documento para Firestore
      final userDoc = {
        'uid': cred.user!.uid,
        'email': email,
        'nombre': nombre,
        'rol': rol,
        'institucion': detectedInst,
        'escuela': null,
        'intereses': <String>[],
        'foto': null,
        'createdAt': Timestamp.fromDate(createdAt),
      };

      // Guardar en colección users
      await _firestore.collection('users').doc(cred.user!.uid).set(userDoc);

      _currentUser = AppUser.fromJson(userDoc);
      _setError(null);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      // Manejo específico de errores de registro
      switch (e.code) {
        case 'email-already-in-use':
          _setError('Este correo ya está registrado.');
          break;
        case 'invalid-email':
          _setError('El correo no tiene un formato válido.');
          break;
        case 'weak-password':
          _setError('La contraseña es demasiado débil.');
          break;
        case 'network-request-failed':
          _setError(
            'No hay conexión a internet. Verifica tu red e inténtalo de nuevo.',
          );
          break;
        default:
          _setError('No se pudo crear la cuenta. Intenta de nuevo.');
      }
      _setLoading(false);
      return false;
    } on SocketException {
      _setError(
        'No hay conexión a internet. Verifica tu red e inténtalo de nuevo.',
      );
      _setLoading(false);
      return false;
    } catch (e) {
      // Cualquier otro error inesperado
      _setError('Ocurrió un error al registrar al usuario. Intenta de nuevo.');
      _setLoading(false);
      return false;
    }
  }

  // =========================
  // Login
  // =========================
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    clearError();

    try {
      // IMPORTANTE:
      // Asegúrate de que AuthService.login NO envuelva los errores
      // en Exception genérica tipo: Exception('Error en login: $e')
      // sino que deje pasar FirebaseAuthException y SocketException.
      final user = await _authService.login(email, password);

      _currentUser = user;
      await _notificationService.subscribeToUserNotifications(user.uid);

      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      // Errores típicos de login
      switch (e.code) {
        case 'user-not-found':
          _setError('No existe una cuenta con ese correo.');
          break;
        case 'wrong-password':
        case 'invalid-credential': // 👈 AQUÍ EL CAMBIO
          _setError('Correo o contraseña incorrectos.');
          break;
        case 'invalid-email':
          _setError('El correo no tiene un formato válido.');
          break;
        case 'user-disabled':
          _setError('Esta cuenta ha sido deshabilitada.');
          break;
        case 'network-request-failed':
          _setError(
            'No hay conexión a internet. Verifica tu red e inténtalo de nuevo.',
          );
          break;
        default:
          _setError('No se pudo iniciar sesión. Intenta de nuevo.');
      }
    } on SocketException {
      _setError(
        'No hay conexión a internet. Verifica tu red e inténtalo de nuevo.',
      );
    } catch (e) {
      // Si AuthService.login aún lanza Exception('Error en login: ...')
      // llegaremos aquí. No mostramos el mensaje feo.
      _setError('No se pudo iniciar sesión. Intenta de nuevo.');
    }

    _setLoading(false);
    return false;
  }

  // =========================
  // Logout
  // =========================
  Future<void> logout() async {
    _setLoading(true);
    clearError();

    await _authService.logout();
    _currentUser = null;

    _setLoading(false);
    notifyListeners();
  }

  // =========================
  // Reset password
  // =========================
  Future<bool> resetPassword(String email) async {
    _setLoading(true);
    clearError();

    try {
      await _authService.resetPassword(email);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      String msg;
      switch (e.code) {
        case 'invalid-email':
          msg = 'El correo no tiene un formato válido.';
          break;
        case 'user-not-found':
          msg = 'No existe una cuenta registrada con este correo.';
          break;
        case 'too-many-requests':
          msg = 'Has hecho demasiadas solicitudes. Intenta más tarde.';
          break;
        case 'network-request-failed':
          msg = 'Error de red. Revisa tu conexión a internet.';
          break;
        default:
          msg = 'Ocurrió un error al enviar el correo de recuperación.';
      }
      _setError(msg);
      _setLoading(false);
      return false;
    } on SocketException {
      _setError(
        'No hay conexión a internet. Verifica tu red e inténtalo de nuevo.',
      );
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('Error inesperado. Intenta de nuevo.');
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
    clearError();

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
      _setError('Error al actualizar perfil. Intenta de nuevo.');
      _setLoading(false);
      return false;
    }
  }
}
