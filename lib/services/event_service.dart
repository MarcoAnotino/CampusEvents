import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event_model.dart';

class EventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Crear evento
  Future<String> createEvent({
    required String titulo,
    required String descripcion,
    required String categoria,
    required DateTime fecha,
    required String hora,
    required String ubicacion,
    required int capacidad,
    required String organizadorId,
    String? imagen,

    // NUEVO: campus
    String? institucion,
    String? escuela,
  }) async {
    try {
      final now = DateTime.now();

      DocumentReference<Map<String, dynamic>> docRef =
      await _firestore.collection('events').add({
        'titulo': titulo,
        'descripcion': descripcion,
        'categoria': categoria,
        'fecha': fecha,
        'hora': hora,
        'ubicacion': ubicacion,
        'capacidad': capacidad,
        'asistentes': 0,
        'organizadorId': organizadorId,
        'imagen': imagen,
        'estado': 'activo',
        'createdAt': now,
        'updatedAt': now,
        'institucion': institucion,
        'escuela': escuela,
      });

      return docRef.id;
    } catch (e) {
      throw Exception('Error al crear evento: $e');
    }
  }

  // Obtener todos los eventos (por campus)
  Future<List<Event>> getAllEvents({
    String? institucion,
    String? escuela,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('events')
          .where('estado', isEqualTo: 'activo');

      if (institucion != null) {
        query = query.where('institucion', isEqualTo: institucion);
      }
      if (escuela != null) {
        query = query.where('escuela', isEqualTo: escuela);
      }

      query = query.orderBy('fecha');

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => Event.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener eventos: $e');
    }
  }

  // Obtener evento por ID
  Future<Event?> getEventById(String eventId) async {
    try {
      final doc = await _firestore.collection('events').doc(eventId).get();

      if (doc.exists) {
        return Event.fromJson(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      throw Exception('Error al obtener evento: $e');
    }
  }

  // Filtrar eventos por categoría (respetando campus)
  Future<List<Event>> filterByCategory(
      String categoria, {
        String? institucion,
        String? escuela,
      }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('events')
          .where('categoria', isEqualTo: categoria)
          .where('estado', isEqualTo: 'activo');

      if (institucion != null) {
        query = query.where('institucion', isEqualTo: institucion);
      }
      if (escuela != null) {
        query = query.where('escuela', isEqualTo: escuela);
      }

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => Event.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Error al filtrar eventos: $e');
    }
  }

  // Filtrar eventos por fecha (entre dos fechas)
  Future<List<Event>> filterByDateRange(
      DateTime startDate,
      DateTime endDate, {
        String? institucion,
        String? escuela,
      }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('events')
          .where('fecha', isGreaterThanOrEqualTo: startDate)
          .where('fecha', isLessThanOrEqualTo: endDate)
          .where('estado', isEqualTo: 'activo');

      if (institucion != null) {
        query = query.where('institucion', isEqualTo: institucion);
      }
      if (escuela != null) {
        query = query.where('escuela', isEqualTo: escuela);
      }

      query = query.orderBy('fecha');

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => Event.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Error al filtrar por fecha: $e');
    }
  }

  // Obtener eventos del usuario (como organizador)
  Future<List<Event>> getUserEvents(String organizadorId) async {
    try {
      final snapshot = await _firestore
          .collection('events')
          .where('organizadorId', isEqualTo: organizadorId)
          .orderBy('fecha', descending: false)
          .get();

      return snapshot.docs
          .map((doc) =>
          Event.fromJson(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener eventos del usuario: $e');
    }
  }

  // Actualizar evento
  // Actualizar evento
  Future<void> updateEvent(
      String eventId, {
        required String titulo,
        required String descripcion,
        required DateTime fecha,
        required String hora,
        required String ubicacion,
        required int capacidad,
        String? imagen,
      }) async {
    try {
      final updateData = <String, dynamic>{
        'titulo': titulo,
        'descripcion': descripcion,
        'fecha': fecha,
        'hora': hora,
        'ubicacion': ubicacion,
        'capacidad': capacidad,
        'updatedAt': DateTime.now(),
      };

      // Solo actualizamos imagen si viene un valor (no tocamos si es null)
      if (imagen != null) {
        updateData['imagen'] = imagen;
      }

      await _firestore.collection('events').doc(eventId).update(updateData);
    } catch (e) {
      throw Exception('Error al actualizar evento: $e');
    }
  }


  // Cancelar evento
  Future<void> cancelEvent(String eventId, {String? motivo}) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'estado': 'cancelado',
        'motivoCancelacion': motivo,
        'cancelledAt': DateTime.now(),
        'updatedAt': DateTime.now(),
      });
    } catch (e) {
      throw Exception('Error al cancelar evento: $e');
    }
  }


  // Incrementar contador de asistentes
  Future<void> incrementAttendees(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'asistentes': FieldValue.increment(1),
      });
    } catch (e) {
      throw Exception('Error al incrementar asistentes: $e');
    }
  }

  // Decrementar contador de asistentes
  Future<void> decrementAttendees(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'asistentes': FieldValue.increment(-1),
      });
    } catch (e) {
      throw Exception('Error al decrementar asistentes: $e');
    }
  }
}
