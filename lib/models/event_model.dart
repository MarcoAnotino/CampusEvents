import 'package:cloud_firestore/cloud_firestore.dart';

class Event {
  final String id;
  final String titulo;
  final String descripcion;
  final String categoria;
  final DateTime fecha;
  final String hora;
  final String ubicacion;
  final int capacidad;
  final int asistentes;
  final String organizadorId;
  final String? imagen;
  final String estado; // 'activo', 'cancelado', etc.
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Contexto de campus
  final String? institucion; // UNAM, IPN, UAM, etc.
  final String? escuela;     // ESCOM, FES Aragón, etc.

  Event({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.categoria,
    required this.fecha,
    required this.hora,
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
  });

  /// copyWith para actualizar campos puntuales sin recrear todo a mano
  Event copyWith({
    String? id,
    String? titulo,
    String? descripcion,
    String? categoria,
    DateTime? fecha,
    String? hora,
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
  }) {
    return Event(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      categoria: categoria ?? this.categoria,
      fecha: fecha ?? this.fecha,
      hora: hora ?? this.hora,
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
    );
  }

  factory Event.fromJson(Map<String, dynamic> json, String id) {
    // fecha
    DateTime fecha;
    final rawFecha = json['fecha'];
    if (rawFecha is Timestamp) {
      fecha = rawFecha.toDate();
    } else if (rawFecha is DateTime) {
      fecha = rawFecha;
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
    } else if (rawCreated is DateTime) {
      created = rawCreated;
    } else if (rawCreated is String) {
      created = DateTime.tryParse(rawCreated) ?? DateTime.now();
    } else {
      created = DateTime.now();
    }

    // updatedAt (opcional)
    DateTime? updated;
    final rawUpdated = json['updatedAt'];
    if (rawUpdated is Timestamp) {
      updated = rawUpdated.toDate();
    } else if (rawUpdated is DateTime) {
      updated = rawUpdated;
    } else if (rawUpdated is String) {
      updated = DateTime.tryParse(rawUpdated);
    }

    return Event(
      id: id,
      titulo: json['titulo'] ?? '',
      descripcion: json['descripcion'] ?? '',
      categoria: json['categoria'] ?? '',
      fecha: fecha,
      hora: json['hora'] ?? '',
      ubicacion: json['ubicacion'] ?? '',
      capacidad: (json['capacidad'] as int?) ?? 0,
      asistentes: (json['asistentes'] as int?) ?? 0,
      organizadorId: json['organizadorId'] ?? '',
      imagen: json['imagen'] as String?,
      estado: json['estado'] ?? 'activo',
      createdAt: created,
      updatedAt: updated,
      institucion: json['institucion'] as String?,
      escuela: json['escuela'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'titulo': titulo,
      'descripcion': descripcion,
      'categoria': categoria,
      'fecha': Timestamp.fromDate(fecha),
      'hora': hora,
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
    };
  }
}
