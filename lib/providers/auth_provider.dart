import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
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
    try {
      _isLoading = true;
      notifyListeners();

      // Validación de correo institucional
      if (!isInstitutionalEmail(email)) {
        _errorMessage =
        'Solo se permiten correos institucionales UNAM, IPN o UAM.';
        _isLoading = false;
        notifyListeners();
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
      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al registrar usuario: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // =========================
  // Login
  // =========================
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.login(email, password);
      _currentUser = user;

      await _notificationService.subscribeToUserNotifications(user.uid);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // =========================
  // Logout
  // =========================
  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }

  // =========================
  // Reset password
  // =========================
  Future<bool> resetPassword(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.resetPassword(email);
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

      _errorMessage = msg;
      return false;
    } catch (e) {
      _errorMessage = 'Error inesperado: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // =========================
  // Actualizar escuela del usuario
  // =========================
  Future<void> updateUserSchool(String escuela) async {
    if (_currentUser == null) return;

    await _firestore
        .collection('users')
        .doc(_currentUser!.uid)
        .update({'escuela': escuela});

    // Usamos copyWith para no perder otros campos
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

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.updateProfile(
        uid: _currentUser!.uid,
        nombre: nombre,
        foto: foto,
        intereses: intereses,
      );

      // Actualizar en memoria
      _currentUser = _currentUser!.copyWith(
        nombre: nombre,
        foto: foto ?? _currentUser!.foto,
        intereses: intereses ?? _currentUser!.intereses,
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al actualizar perfil: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }


  // =========================
  // Limpiar error
  // =========================
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
