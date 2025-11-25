// lib/screens/events/event_attendees_screen.dart
import 'package:flutter/material.dart';

import '../../services/registration_service.dart';
import '../../models/registration_model.dart';

class _AttendeeInfo {
  final String nombre;
  final String email;
  final DateTime fechaRegistro;
  final String? foto;

  _AttendeeInfo({
    required this.nombre,
    required this.email,
    required this.fechaRegistro,
    this.foto,
  });
}

class EventAttendeesScreen extends StatelessWidget {
  final String eventId;

  const EventAttendeesScreen({
    Key? key,
    required this.eventId,
  }) : super(key: key);

  Future<List<_AttendeeInfo>> _loadAttendees() async {
    final regService = RegistrationService();

    // 1. Obtener registrations del evento
    final List<Registration> regs =
    await regService.getEventAttendees(eventId);

    if (regs.isEmpty) return [];

    // 2. Convertir cada registro a _AttendeeInfo usando los campos duplicados
    return regs.map((reg) {
      return _AttendeeInfo(
        nombre: reg.nombreUsuario.isNotEmpty
            ? reg.nombreUsuario
            : 'Sin nombre',
        email: reg.emailUsuario,
        fechaRegistro: reg.fechaRegistro,
        foto: reg.fotoUsuario,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistentes'),
        centerTitle: true,
      ),
      body: FutureBuilder<List<_AttendeeInfo>>(
        future: _loadAttendees(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Error al cargar asistentes: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final attendees = snapshot.data ?? [];

          if (attendees.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Aún no hay asistentes registrados.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16.0),
            itemCount: attendees.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final a = attendees[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: (a.foto != null && a.foto!.isNotEmpty)
                      ? NetworkImage(a.foto!)
                      : null,
                  child: (a.foto == null || a.foto!.isEmpty)
                      ? Text(
                    a.nombre.isNotEmpty ? a.nombre[0].toUpperCase() : '?',
                  )
                      : null,
                ),
                title: Text(a.nombre),
                subtitle: Text(a.email),
                trailing: Text(
                  '${a.fechaRegistro.day.toString().padLeft(2, '0')}/'
                      '${a.fechaRegistro.month.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              );

            },
          );
        },
      ),
    );
  }
}
