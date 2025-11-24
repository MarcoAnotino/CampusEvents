import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart'; // AppUser

class AuthService {
  final fb.FirebaseAuth _auth = fb.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Registro
  Future<AppUser> register({
    required String email,
    required String password,
    required String nombre,
    required String rol,
  }) async {
    try {
      // Crear usuario en Firebase Auth
      fb.UserCredential result =
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final appUser = AppUser(
        uid: result.user!.uid,
        email: email,
        nombre: nombre,
        rol: rol,
        createdAt: DateTime.now(),
      );

      // Guardar en Firestore
      await _firestore
          .collection('users')
          .doc(result.user!.uid)
          .set(appUser.toJson());

      return appUser;
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        throw Exception('Contraseña muy débil');
      } else if (e.code == 'email-already-in-use') {
        throw Exception('Email ya registrado');
      }
      throw Exception('Error en registro: ${e.message}');
    }
  }

  // Login
  Future<AppUser> login(String email, String password) async {
    try {
      fb.UserCredential result =
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Obtener datos del usuario de Firestore
      final doc = await _firestore
          .collection('users')
          .doc(result.user!.uid)
          .get();

      if (doc.exists) {
        return AppUser.fromJson(
          doc.data() as Map<String, dynamic>,
        );
      }

      throw Exception('Usuario no encontrado en Firestore');
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception('Usuario no encontrado');
      } else if (e.code == 'wrong-password') {
        throw Exception('Contraseña incorrecta');
      }
      throw Exception('Error en login: ${e.message}');
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Recuperar contraseña
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw Exception('Error al enviar email de recuperación: $e');
    }
  }

  // Obtener usuario actual (AppUser)
  Future<AppUser?> getCurrentUser() async {
    final fb.User? currentFirebaseUser = _auth.currentUser;

    if (currentFirebaseUser != null) {
      final doc = await _firestore
          .collection('users')
          .doc(currentFirebaseUser.uid)
          .get();

      if (doc.exists) {
        return AppUser.fromJson(
          doc.data() as Map<String, dynamic>,
        );
      }
    }
    return null;
  }

  // Verificar si está autenticado
  bool isAuthenticated() {
    return _auth.currentUser != null;
  }

  // Obtener UID actual
  String? getCurrentUID() {
    return _auth.currentUser?.uid;
  }

  // Actualizar perfil de usuario
  Future<void> updateProfile({
    required String uid,
    required String nombre,
    String? foto,
    List<String>? intereses,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'nombre': nombre,
        if (foto != null) 'foto': foto,
        if (intereses != null) 'intereses': intereses,
        'updatedAt': DateTime.now(),
      });
    } catch (e) {
      throw Exception('Error al actualizar perfil: $e');
    }
  }
}
