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
  // Limpiar error
  // =========================
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
