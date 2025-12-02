import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart'; // AppUser

class AuthService {
  final fb.FirebaseAuth _auth = fb.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ======================
  // LOGIN
  // ======================
  Future<AppUser> login(String email, String password) async {
    // 🔹 Si hay error de Auth (correo no existe, contraseña mala, etc.),
    //    Firebase lanza FirebaseAuthException y sube tal cual.
    final fb.UserCredential result =
    await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    // 🔹 Después de autenticarse, buscamos el doc en Firestore
    final doc = await _firestore
        .collection('users')
        .doc(result.user!.uid)
        .get();

    if (!doc.exists) {
      // Aquí puedes decidir qué hacer.
      // De momento lanzo una Exception, pero CON MENSAJE CLARO.
      throw Exception(
        'Usuario autenticado pero sin perfil en Firestore. Contacta al administrador.',
      );
    }

    return AppUser.fromJson(doc.data() as Map<String, dynamic>);
  }

  // ===== Registro =====
  // OJO: ya no lo usa tu AuthProvider (él hace el registro directo),
  // pero lo dejo limpio por si lo reutilizas.
  Future<AppUser> register({
    required String email,
    required String password,
    required String nombre,
    required String rol,
  }) async {
    // Dejamos que FirebaseAuth lance FirebaseAuthException si hay error
    final fb.UserCredential result =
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

    await _firestore
        .collection('users')
        .doc(result.user!.uid)
        .set(appUser.toJson());

    return appUser;
  }

  // ===== Logout =====
  Future<void> logout() async {
    await _auth.signOut();
  }

  // ===== Recuperar contraseña =====
  Future<void> resetPassword(String email) async {
    // Dejamos que FirebaseAuth mande FirebaseAuthException si algo falla
    await _auth.sendPasswordResetEmail(email: email);
  }

  // ===== Obtener usuario actual (AppUser) =====
  Future<AppUser?> getCurrentUser() async {
    final fb.User? currentFirebaseUser = _auth.currentUser;

    if (currentFirebaseUser != null) {
      final doc = await _firestore
          .collection('users')
          .doc(currentFirebaseUser.uid)
          .get();

      if (doc.exists) {
        return AppUser.fromJson(doc.data() as Map<String, dynamic>);
      }
    }
    return null;
  }

  // ===== Verificar si está autenticado =====
  bool isAuthenticated() {
    return _auth.currentUser != null;
  }

  // ===== Obtener UID actual =====
  String? getCurrentUID() {
    return _auth.currentUser?.uid;
  }

  // ===== Actualizar perfil de usuario =====
  Future<void> updateProfile({
    required String uid,
    required String nombre,
    String? foto,
    List<String>? intereses,
  }) async {
    await _firestore.collection('users').doc(uid).update({
      'nombre': nombre,
      if (foto != null) 'foto': foto,
      if (intereses != null) 'intereses': intereses,
      'updatedAt': DateTime.now(),
    });
  }
}
