// lib/models/notification_preferences_model.dart

class NotificationPreferences {
  final bool confirmaciones; // Recibir confirmación al registrarse a un evento
  final bool recordatorios; // Recibir recordatorios de eventos próximos
  final double recordatorioTiempo; // Tiempo del recordatorio en horas: 24, 12, 1, 0.5
  final bool cambiosEvento; // Recibir notificaciones de cambios en eventos
  final bool nuevoRegistro; // (Solo organizadores) Recibir notificación de nuevos registros

  const NotificationPreferences({
    this.confirmaciones = true,
    this.recordatorios = true,
    this.recordatorioTiempo = 24,
    this.cambiosEvento = true,
    this.nuevoRegistro = true,
  });

  /// Factory desde Map (Firestore)
  factory NotificationPreferences.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return const NotificationPreferences(); // Valores por defecto
    }

    return NotificationPreferences(
      confirmaciones: map['confirmaciones'] as bool? ?? true,
      recordatorios: map['recordatorios'] as bool? ?? true,
      recordatorioTiempo: (map['recordatorioTiempo'] as num?)?.toDouble() ?? 24,
      cambiosEvento: map['cambiosEvento'] as bool? ?? true,
      nuevoRegistro: map['nuevoRegistro'] as bool? ?? true,
    );
  }

  /// Convertir a Map para guardar en Firestore
  Map<String, dynamic> toMap() {
    return {
      'confirmaciones': confirmaciones,
      'recordatorios': recordatorios,
      'recordatorioTiempo': recordatorioTiempo,
      'cambiosEvento': cambiosEvento,
      'nuevoRegistro': nuevoRegistro,
    };
  }

  /// copyWith para actualizar campos específicos
  NotificationPreferences copyWith({
    bool? confirmaciones,
    bool? recordatorios,
    double? recordatorioTiempo,
    bool? cambiosEvento,
    bool? nuevoRegistro,
  }) {
    return NotificationPreferences(
      confirmaciones: confirmaciones ?? this.confirmaciones,
      recordatorios: recordatorios ?? this.recordatorios,
      recordatorioTiempo: recordatorioTiempo ?? this.recordatorioTiempo,
      cambiosEvento: cambiosEvento ?? this.cambiosEvento,
      nuevoRegistro: nuevoRegistro ?? this.nuevoRegistro,
    );
  }

  /// Obtener la etiqueta del tiempo de recordatorio
  String get recordatorioTiempoLabel {
    if (recordatorioTiempo == 24) return '24 horas antes';
    if (recordatorioTiempo == 12) return '12 horas antes';
    if (recordatorioTiempo == 1) return '1 hora antes';
    if (recordatorioTiempo == 0.5) return '30 minutos antes';
    return '$recordatorioTiempo horas antes';
  }
}
