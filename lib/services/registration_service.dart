import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/registration_model.dart';

class RegistrationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Registrar usuario a evento
  Future<String> registerToEvent({
    required String usuarioId,
    required String eventoId,

    // 🔹 Nuevos parámetros
    required String nombreUsuario,
    required String emailUsuario,
    String? institucionUsuario,
    String? escuelaUsuario,
    String? fotoUsuario,
  }) async {
    try {
      // Verificar si ya está registrado
      QuerySnapshot existingRegistration = await _firestore
          .collection('registrations')
          .where('usuarioId', isEqualTo: usuarioId)
          .where('eventoId', isEqualTo: eventoId)
          .get();

      if (existingRegistration.docs.isNotEmpty) {
        throw Exception('Ya estás registrado en este evento');
      }

      DocumentReference docRef =
      await _firestore.collection('registrations').add({
        'usuarioId': usuarioId,
        'eventoId': eventoId,
        'estado': 'registrado',
        'fechaRegistro': DateTime.now(),
        'notificacionesActivadas': true,

        // 🔹 Datos duplicados del usuario
        'nombreUsuario': nombreUsuario,
        'emailUsuario': emailUsuario,
        'institucionUsuario': institucionUsuario,
        'escuelaUsuario': escuelaUsuario,
        'fotoUsuario': fotoUsuario,
      });

      return docRef.id;
    } catch (e) {
      throw Exception('Error al registrarse: $e');
    }
  }

  // Cancelar registro
  Future<void> cancelRegistration(String registrationId) async {
    try {
      await _firestore
          .collection('registrations')
          .doc(registrationId)
          .delete();
    } catch (e) {
      throw Exception('Error al cancelar registro: $e');
    }
  }

  // Obtener registros del usuario
  Future<List<Registration>> getUserRegistrations(String usuarioId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('registrations')
          .where('usuarioId', isEqualTo: usuarioId)
          .get();

      return snapshot.docs
          .map((doc) => Registration.fromJson(
          doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener registros: $e');
    }
  }

  // Obtener asistentes de un evento
  Future<List<Registration>> getEventAttendees(String eventoId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('registrations')
          .where('eventoId', isEqualTo: eventoId)
          .where('estado', isEqualTo: 'registrado')
          .get();

      return snapshot.docs
          .map((doc) => Registration.fromJson(
          doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener asistentes: $e');
    }
  }

  // Verificar si usuario está registrado a evento
  Future<bool> isUserRegistered(String usuarioId, String eventoId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('registrations')
          .where('usuarioId', isEqualTo: usuarioId)
          .where('eventoId', isEqualTo: eventoId)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      throw Exception('Error al verificar registro: $e');
    }
  }

  // Obtener ID de registro (para cancelar)
  Future<String?> getRegistrationId(String usuarioId, String eventoId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('registrations')
          .where('usuarioId', isEqualTo: usuarioId)
          .where('eventoId', isEqualTo: eventoId)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs.first.id;
      }
      return null;
    } catch (e) {
      throw Exception('Error al obtener registro: $e');
    }
  }
}