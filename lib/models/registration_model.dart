// lib/models/registration_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Registration {
  final String id;
  final String usuarioId;
  final String eventoId;
  final String estado; // 'registrado', 'cancelado', etc.
  final DateTime fechaRegistro;
  final bool notificacionesActivadas;

  // 🔹 Nuevos campos duplicados del usuario
  final String nombreUsuario;
  final String emailUsuario;
  final String? institucionUsuario;
  final String? escuelaUsuario;
  final String? fotoUsuario;

  Registration({
    required this.id,
    required this.usuarioId,
    required this.eventoId,
    required this.estado,
    required this.fechaRegistro,
    required this.notificacionesActivadas,
    required this.nombreUsuario,
    required this.emailUsuario,
    this.institucionUsuario,
    this.escuelaUsuario,
    this.fotoUsuario,
  });

  factory Registration.fromJson(Map<String, dynamic> json, String id) {
    // Manejo flexible de fechaRegistro
    DateTime fecha;
    final rawFecha = json['fechaRegistro'];

    if (rawFecha is Timestamp) {
      fecha = rawFecha.toDate();
    } else if (rawFecha is DateTime) {
      fecha = rawFecha;
    } else if (rawFecha is String) {
      fecha = DateTime.tryParse(rawFecha) ?? DateTime.now();
    } else {
      fecha = DateTime.now();
    }

    return Registration(
      id: id,
      usuarioId: json['usuarioId'] ?? '',
      eventoId: json['eventoId'] ?? '',
      estado: json['estado'] ?? 'registrado',
      fechaRegistro: fecha,
      notificacionesActivadas:
      (json['notificacionesActivadas'] as bool?) ?? true,

      // 🔹 Si no existen (registros viejos), damos valores por defecto
      nombreUsuario: (json['nombreUsuario'] ?? '') as String,
      emailUsuario: (json['emailUsuario'] ?? '') as String,
      institucionUsuario: json['institucionUsuario'] as String?,
      escuelaUsuario: json['escuelaUsuario'] as String?,
      fotoUsuario: json['fotoUsuario'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'usuarioId': usuarioId,
      'eventoId': eventoId,
      'estado': estado,
      'fechaRegistro': Timestamp.fromDate(fechaRegistro),
      'notificacionesActivadas': notificacionesActivadas,

      // 🔹 Nuevos campos
      'nombreUsuario': nombreUsuario,
      'emailUsuario': emailUsuario,
      'institucionUsuario': institucionUsuario,
      'escuelaUsuario': escuelaUsuario,
      'fotoUsuario': fotoUsuario,
    };
  }
}
