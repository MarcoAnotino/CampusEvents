import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event_model.dart';

class EventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // =========================
  // Crear evento
  // =========================
  Future<String> createEvent({
    required String titulo,
    required String descripcion,
    required String categoria,
    required DateTime fecha,
    required String hora,
    String? horaFin,
    required String ubicacion,
    required int capacidad,
    required String organizadorId,
    String? imagen,
    String? institucion,
    String? escuela,
  }) async {
    try {
      final now = DateTime.now();

      final docRef = await _firestore.collection('events').add({
        'titulo': titulo,
        'descripcion': descripcion,
        'categoria': categoria,
        'fecha': Timestamp.fromDate(fecha),
        'hora': hora,
        if (horaFin != null && horaFin.isNotEmpty) 'horaFin': horaFin,
        'ubicacion': ubicacion,
        'capacidad': capacidad,
        'asistentes': 0,
        'organizadorId': organizadorId,
        'imagen': imagen,
        'estado': 'activo',
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
        'institucion': institucion,
        'escuela': escuela,
        // Moderación
        'aprobado': false,
        'estadoModeracion': 'pendiente',
        'moderadorId': null,
        'motivoRechazo': null,
      });

      return docRef.id;
    } catch (e) {
      throw Exception('Error al crear evento: $e');
    }
  }

  // =========================
  // Obtener todos los eventos (por campus)
  // =========================
  Future<List<Event>> getAllEvents({
    String? institucion,
    String? escuela,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('events')
          .where('estado', isEqualTo: 'activo')
          .where('aprobado', isEqualTo: true);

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

  // =========================
  // Obtener evento por ID
  // =========================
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

  // =========================
  // Filtrar eventos por categoría (respetando campus)
  // =========================
  Future<List<Event>> filterByCategory(
    String categoria, {
    String? institucion,
    String? escuela,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('events')
          .where('categoria', isEqualTo: categoria)
          .where('estado', isEqualTo: 'activo')
          .where('aprobado', isEqualTo: true);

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

  // =========================
  // Filtrar eventos por rango de fechas
  // =========================
  Future<List<Event>> filterByDateRange(
    DateTime startDate,
    DateTime endDate, {
    String? institucion,
    String? escuela,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('events')
          .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('fecha', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .where('estado', isEqualTo: 'activo')
          .where('aprobado', isEqualTo: true);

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

  // =========================
  // Obtener eventos del usuario (organizador)
  // =========================
  Future<List<Event>> getUserEvents(String organizadorId) async {
    try {
      final snapshot = await _firestore
          .collection('events')
          .where('organizadorId', isEqualTo: organizadorId)
          .orderBy('fecha', descending: false)
          .get();

      return snapshot.docs
          .map(
            (doc) => Event.fromJson(doc.data() as Map<String, dynamic>, doc.id),
          )
          .toList();
    } catch (e) {
      throw Exception('Error al obtener eventos del usuario: $e');
    }
  }

  // =========================
  // Actualizar evento
  // =========================
  Future<void> updateEvent(
    String eventId, {
    required String titulo,
    required String descripcion,
    required DateTime fecha,
    required String hora,
    String? horaFin,
    required String ubicacion,
    required int capacidad,
    String? imagen,
  }) async {
    try {
      final now = DateTime.now();

      final dataToUpdate = <String, dynamic>{
        'titulo': titulo,
        'descripcion': descripcion,
        'fecha': Timestamp.fromDate(fecha),
        'hora': hora,
        'ubicacion': ubicacion,
        'capacidad': capacidad,
        'updatedAt': Timestamp.fromDate(now),
      };

      // Manejo de horaFin (puede venir null para "no tocarla")
      if (horaFin != null) {
        if (horaFin.isEmpty) {
          dataToUpdate['horaFin'] = null;
        } else {
          dataToUpdate['horaFin'] = horaFin;
        }
      }

      // Solo actualizamos imagen si viene un valor (no tocamos si es null)
      if (imagen != null) {
        dataToUpdate['imagen'] = imagen;
      }

      await _firestore.collection('events').doc(eventId).update(dataToUpdate);
    } catch (e) {
      throw Exception('Error al actualizar evento: $e');
    }
  }

  // =========================
  // Cancelar evento
  // =========================
  Future<void> cancelEvent(String eventId, {String? motivo}) async {
    try {
      final now = DateTime.now();
      await _firestore.collection('events').doc(eventId).update({
        'estado': 'cancelado',
        'motivoCancelacion': motivo,
        'cancelledAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });
    } catch (e) {
      throw Exception('Error al cancelar evento: $e');
    }
  }

  // =========================
  // Incrementar/decrementar asistentes
  // =========================
  Future<void> incrementAttendees(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'asistentes': FieldValue.increment(1),
      });
    } catch (e) {
      throw Exception('Error al incrementar asistentes: $e');
    }
  }

  Future<void> decrementAttendees(String eventId) async {
    try {
      await _firestore.collection('events').doc(eventId).update({
        'asistentes': FieldValue.increment(-1),
      });
    } catch (e) {
      throw Exception('Error al decrementar asistentes: $e');
    }
  }

  // =========================
  // Moderación: eventos pendientes
  // =========================
  Future<List<Event>> getPendingEvents({
    String? institucion,
    String? escuela,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('events')
          .where('estadoModeracion', isEqualTo: 'pendiente')
          .where('estado', isEqualTo: 'activo');

      if (institucion != null) {
        query = query.where('institucion', isEqualTo: institucion);
      }
      if (escuela != null) {
        query = query.where('escuela', isEqualTo: escuela);
      }

      query = query.orderBy('createdAt');

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => Event.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener eventos pendientes: $e');
    }
  }

  // =========================
  // Aprobar evento
  // =========================
  Future<void> approveEvent({
    required String eventId,
    required String adminId,
  }) async {
    try {
      final now = DateTime.now();
      await _firestore.collection('events').doc(eventId).update({
        'aprobado': true,
        'estadoModeracion': 'aprobado',
        'moderadorId': adminId,
        'motivoRechazo': null,
        'updatedAt': Timestamp.fromDate(now),
        'fechaAprobacion': Timestamp.fromDate(now),
      });
    } catch (e) {
      throw Exception('Error al aprobar evento: $e');
    }
  }

  // =========================
  // Rechazar evento
  // =========================
  Future<void> rejectEvent({
    required String eventId,
    required String adminId,
    String? motivo,
  }) async {
    try {
      final now = DateTime.now();
      await _firestore.collection('events').doc(eventId).update({
        'aprobado': false,
        'estadoModeracion': 'rechazado',
        'moderadorId': adminId,
        'motivoRechazo': motivo,
        'updatedAt': Timestamp.fromDate(now),
        'fechaRechazo': Timestamp.fromDate(now),
      });
    } catch (e) {
      throw Exception('Error al rechazar evento: $e');
    }
  }

  // =========================
  // Eliminar evento (solo para eventos rechazados o cancelados)
  // =========================
  Future<void> deleteEvent(String eventId) async {
    try {
      // Usar batch para eliminar el evento y sus registros de forma atómica
      final batch = _firestore.batch();

      // Eliminar el documento del evento
      final eventRef = _firestore.collection('events').doc(eventId);
      batch.delete(eventRef);

      // Obtener y eliminar todos los registros asociados
      final registrationsSnapshot = await _firestore
          .collection('registrations')
          .where('eventoId', isEqualTo: eventId)
          .get();

      for (var doc in registrationsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Ejecutar todas las eliminaciones
      await batch.commit();

      print(
        'Evento $eventId y ${registrationsSnapshot.size} registros eliminados',
      );
    } catch (e) {
      throw Exception('Error al eliminar evento: $e');
    }
  }

  // =========================
  // Obtener TODOS los eventos para admin (sin filtrar por estado de moderación)
  // =========================
  Future<List<Event>> getAllEventsForAdmin({
    String? institucion,
    String? escuela,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore.collection('events');

      // Solo filtrar por institución y escuela, NO por aprobado ni estadoModeracion
      if (institucion != null) {
        query = query.where('institucion', isEqualTo: institucion);
      }
      if (escuela != null) {
        query = query.where('escuela', isEqualTo: escuela);
      }

      query = query.orderBy('createdAt', descending: true);

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => Event.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener todos los eventos para admin: $e');
    }
  }
}
