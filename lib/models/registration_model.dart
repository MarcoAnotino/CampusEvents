import 'package:cloud_firestore/cloud_firestore.dart';

class Registration {
  final String id;
  final String usuarioId;
  final String eventoId;
  final String estado; // 'registrado', 'cancelado', etc.
  final DateTime fechaRegistro;
  final bool notificacionesActivadas;

  Registration({
    required this.id,
    required this.usuarioId,
    required this.eventoId,
    required this.estado,
    required this.fechaRegistro,
    required this.notificacionesActivadas,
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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'usuarioId': usuarioId,
      'eventoId': eventoId,
      'estado': estado,
      'fechaRegistro': Timestamp.fromDate(fechaRegistro),
      'notificacionesActivadas': notificacionesActivadas,
    };
  }
}
