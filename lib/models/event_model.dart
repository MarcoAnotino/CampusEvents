// lib/models/event_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Event {
  final String id;
  final String titulo;
  final String descripcion;
  final String categoria;
  final DateTime fecha;
  final String hora;
  final String? horaFin;
  final String ubicacion;
  final int capacidad;
  final int asistentes;
  final String organizadorId;
  final String? imagen;
  final String estado; // 'activo', 'cancelado'
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Contexto de campus
  final String? institucion;
  final String? escuela;

  // Cancelación
  final String? motivoCancelacion;
  final DateTime? cancelledAt;

  // Moderación / aprobación
  final bool aprobado;              // true = visible para alumnos
  final String? estadoModeracion;   // 'pendiente', 'aprobado', 'rechazado'
  final String? moderadorId;        // uid del admin que aprobó/rechazó
  final String? motivoRechazo;

  Event({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.categoria,
    required this.fecha,
    required this.hora,
    this.horaFin,
    required this.ubicacion,
    required this.capacidad,
    required this.asistentes,
    required this.organizadorId,
    this.imagen,
    required this.estado,
    required this.createdAt,
    this.updatedAt,
    this.institucion,
    this.escuela,
    this.motivoCancelacion,
    this.cancelledAt,
    this.aprobado = true,
    this.estadoModeracion,
    this.moderadorId,
    this.motivoRechazo,
  });

  Event copyWith({
    String? id,
    String? titulo,
    String? descripcion,
    String? categoria,
    DateTime? fecha,
    String? hora,
    String? horaFin,
    String? ubicacion,
    int? capacidad,
    int? asistentes,
    String? organizadorId,
    String? imagen,
    String? estado,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? institucion,
    String? escuela,
    String? motivoCancelacion,
    DateTime? cancelledAt,
    bool? aprobado,
    String? estadoModeracion,
    String? moderadorId,
    String? motivoRechazo,
  }) {
    return Event(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      categoria: categoria ?? this.categoria,
      fecha: fecha ?? this.fecha,
      hora: hora ?? this.hora,
      horaFin: horaFin ?? this.horaFin,
      ubicacion: ubicacion ?? this.ubicacion,
      capacidad: capacidad ?? this.capacidad,
      asistentes: asistentes ?? this.asistentes,
      organizadorId: organizadorId ?? this.organizadorId,
      imagen: imagen ?? this.imagen,
      estado: estado ?? this.estado,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      institucion: institucion ?? this.institucion,
      escuela: escuela ?? this.escuela,
      motivoCancelacion: motivoCancelacion ?? this.motivoCancelacion,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      aprobado: aprobado ?? this.aprobado,
      estadoModeracion: estadoModeracion ?? this.estadoModeracion,
      moderadorId: moderadorId ?? this.moderadorId,
      motivoRechazo: motivoRechazo ?? this.motivoRechazo,
    );
  }

  factory Event.fromJson(Map<String, dynamic> json, String id) {
    // fecha
    DateTime fecha;
    final rawFecha = json['fecha'];
    if (rawFecha is Timestamp) {
      fecha = rawFecha.toDate();
    } else if (rawFecha is String) {
      fecha = DateTime.tryParse(rawFecha) ?? DateTime.now();
    } else {
      fecha = DateTime.now();
    }

    // createdAt
    DateTime created;
    final rawCreated = json['createdAt'];
    if (rawCreated is Timestamp) {
      created = rawCreated.toDate();
    } else if (rawCreated is String) {
      created = DateTime.tryParse(rawCreated) ?? DateTime.now();
    } else {
      created = DateTime.now();
    }

    // updatedAt
    DateTime? updated;
    final rawUpdated = json['updatedAt'];
    if (rawUpdated is Timestamp) {
      updated = rawUpdated.toDate();
    }

    // cancelledAt
    DateTime? cancelled;
    final rawCancelled = json['cancelledAt'];
    if (rawCancelled is Timestamp) {
      cancelled = rawCancelled.toDate();
    }

    return Event(
      id: id,
      titulo: json['titulo'] ?? '',
      descripcion: json['descripcion'] ?? '',
      categoria: json['categoria'] ?? '',
      fecha: fecha,
      hora: json['hora'] ?? '',
      horaFin: json['horaFin'],
      ubicacion: json['ubicacion'] ?? '',
      capacidad: (json['capacidad'] ?? 0) as int,
      asistentes: (json['asistentes'] ?? 0) as int,
      organizadorId: json['organizadorId'] ?? '',
      imagen: json['imagen'],
      estado: json['estado'] ?? 'activo',
      createdAt: created,
      updatedAt: updated,
      institucion: json['institucion'],
      escuela: json['escuela'],
      motivoCancelacion: json['motivoCancelacion'],
      cancelledAt: cancelled,
      aprobado: json['aprobado'] ?? true,
      estadoModeracion: json['estadoModeracion'],
      moderadorId: json['moderadorId'],
      motivoRechazo: json['motivoRechazo'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'titulo': titulo,
      'descripcion': descripcion,
      'categoria': categoria,
      'fecha': Timestamp.fromDate(fecha),
      'hora': hora,
      'horaFin': horaFin,
      'ubicacion': ubicacion,
      'capacidad': capacidad,
      'asistentes': asistentes,
      'organizadorId': organizadorId,
      'imagen': imagen,
      'estado': estado,
      'createdAt': Timestamp.fromDate(createdAt),
      if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
      'institucion': institucion,
      'escuela': escuela,
      'motivoCancelacion': motivoCancelacion,
      if (cancelledAt != null) 'cancelledAt': Timestamp.fromDate(cancelledAt!),
      'aprobado': aprobado,
      'estadoModeracion': estadoModeracion,
      'moderadorId': moderadorId,
      'motivoRechazo': motivoRechazo,
    };
  }
}
