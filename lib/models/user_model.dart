import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String email;
  final String nombre;
  final String? foto;
  final String rol; // 'estudiante', 'organizador', 'admin'
  final String? institucion; // UNAM, IPN, UAM, OTRA
  final String? escuela;     // ESCOM, FES Aragón, UAM Azcapo, etc.
  final List<String> intereses;
  final bool emailVerified;  // Track if email has been verified
  final String? approvalStatus; // null (estudiantes), 'pending', 'approved', 'rejected' (organizadores)
  final DateTime createdAt;
  
  // Notificaciones
  final List<String> fcmTokens; // Tokens FCM de los dispositivos del usuario
  final Map<String, dynamic>? notificationPrefs; // Preferencias de notificación

  AppUser({
    required this.uid,
    required this.email,
    required this.nombre,
    this.foto,
    required this.rol,
    this.institucion,
    this.escuela,
    List<String>? intereses,
    this.emailVerified = false,
    this.approvalStatus,
    required this.createdAt,
    List<String>? fcmTokens,
    this.notificationPrefs,
  }) : intereses = intereses ?? const [],
       fcmTokens = fcmTokens ?? const [];

  /// Factory desde JSON / Firestore
  factory AppUser.fromJson(Map<String, dynamic> json) {
    // Manejo flexible de createdAt (Timestamp / DateTime / String / null)
    DateTime created;
    final rawCreatedAt = json['createdAt'];

    if (rawCreatedAt is Timestamp) {
      created = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      created = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      created = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      created = DateTime.now();
    }

    return AppUser(
      uid: json['uid'] as String,
      email: json['email'] as String,
      nombre: json['nombre'] as String,
      foto: json['foto'] as String?,
      rol: (json['rol'] ?? 'estudiante') as String,
      institucion: json['institucion'] as String?,
      escuela: json['escuela'] as String?,
      intereses: json['intereses'] != null
          ? List<String>.from(json['intereses'] as List)
          : const [],
      emailVerified: json['emailVerified'] as bool? ?? false,
      approvalStatus: json['approvalStatus'] as String?,
      createdAt: created,
      fcmTokens: json['fcmTokens'] != null
          ? List<String>.from(json['fcmTokens'] as List)
          : const [],
      notificationPrefs: json['notificationPrefs'] as Map<String, dynamic>?,
    );
  }

  /// Para guardar en Firestore
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'nombre': nombre,
      'foto': foto,
      'rol': rol,
      'institucion': institucion,
      'escuela': escuela,
      'intereses': intereses,
      'emailVerified': emailVerified,
      'approvalStatus': approvalStatus,
      'createdAt': Timestamp.fromDate(createdAt),
      'fcmTokens': fcmTokens,
      'notificationPrefs': notificationPrefs,
    };
  }

  /// copyWith para actualizar campos específicos
  AppUser copyWith({
    String? uid,
    String? email,
    String? nombre,
    String? foto,
    String? rol,
    String? institucion,
    String? escuela,
    List<String>? intereses,
    bool? emailVerified,
    String? approvalStatus,
    DateTime? createdAt,
    List<String>? fcmTokens,
    Map<String, dynamic>? notificationPrefs,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      nombre: nombre ?? this.nombre,
      foto: foto ?? this.foto,
      rol: rol ?? this.rol,
      institucion: institucion ?? this.institucion,
      escuela: escuela ?? this.escuela,
      intereses: intereses ?? this.intereses,
      emailVerified: emailVerified ?? this.emailVerified,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      createdAt: createdAt ?? this.createdAt,
      fcmTokens: fcmTokens ?? this.fcmTokens,
      notificationPrefs: notificationPrefs ?? this.notificationPrefs,
    );
  }
}
