import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/registration_provider.dart';
import '../../services/registration_service.dart';
import '../../services/event_service.dart';
import '../../models/registration_model.dart';
import '../../models/event_model.dart';

class MyRegistrationsScreen extends StatefulWidget {
  const MyRegistrationsScreen({Key? key}) : super(key: key);

  @override
  State<MyRegistrationsScreen> createState() => _MyRegistrationsScreenState();
}

class _RegistrationWithEvent {
  final Registration registration;
  final Event event;

  _RegistrationWithEvent({
    required this.registration,
    required this.event,
  });
}

class _MyRegistrationsScreenState extends State<MyRegistrationsScreen> {
  Future<List<_RegistrationWithEvent>>? _future;

  final _regService = RegistrationService();
  final _eventService = EventService();

  @override
  void initState() {
    super.initState();
    // Esperamos al primer frame para leer el AuthProvider con seguridad
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>().currentUser;
      if (auth != null) {
        setState(() {
          _future = _loadRegistrationsWithEvents(auth.uid);
        });
      }
    });
  }

  Future<List<_RegistrationWithEvent>> _loadRegistrationsWithEvents(
      String userId,
      ) async {
    // 1. Obtener registros del usuario
    final List<Registration> regs =
    await _regService.getUserRegistrations(userId);

    if (regs.isEmpty) return [];

    // 2. Por cada registro, obtener el evento correspondiente
    final futures = regs.map((r) async {
      final event = await _eventService.getEventById(r.eventoId); // Event?

      // Si no existe el evento (fue borrado / no encontrado), lo saltamos
      if (event == null) return null;

      return _RegistrationWithEvent(
        registration: r,
        event: event, // aquí ya es no-nulo
      );
    }).toList();

    // Filtramos los nulls y regresamos solo los que tienen Event
    final result = await Future.wait(futures);
    return result.whereType<_RegistrationWithEvent>().toList();
  }

  Future<void> _cancelRegistration(
      BuildContext context,
      _RegistrationWithEvent item,
      ) async {
    final auth = context.read<AuthProvider>().currentUser;
    if (auth == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar registro'),
        content: Text(
          '¿Seguro que quieres cancelar tu registro al evento '
              '"${item.event.titulo}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final regProvider = context.read<RegistrationProvider>();

      final success = await regProvider.cancelRegistration(
        auth.uid,
        item.event.id,
      );

      if (!mounted) return;

      if (success) {
        // Recargamos la lista
        setState(() {
          _future = _loadRegistrationsWithEvents(auth.uid);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registro cancelado'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cancelar registro: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>().currentUser;

    if (auth == null) {
      return const Scaffold(
        body: Center(
          child: Text('Debes iniciar sesión para ver tus registros'),
        ),
      );
    }

    if (_future == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis registros'),
        centerTitle: true,
      ),
      body: FutureBuilder<List<_RegistrationWithEvent>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Colors.red.shade400,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Ocurrió un error al cargar tus registros.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _future = _loadRegistrationsWithEvents(auth.uid);
                        });
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.event_note_outlined,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aún no te has registrado a ningún evento.',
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
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              final event = item.event;

              // Si tu Registration tiene un campo estado, lo puedes usar aquí
              const String estado = 'Registrado';

              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 1.5,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    context.push('/event-detail/${event.id}');
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Título
                        Text(
                          event.titulo,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Fecha + ubicación
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${event.fecha.day.toString().padLeft(2, '0')}/'
                                  '${event.fecha.month.toString().padLeft(2, '0')}/'
                                  '${event.fecha.year}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                event.ubicacion,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Estado + botón cancelar
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                estado,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () {
                                _cancelRegistration(context, item);
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.red.shade700,
                              ),
                              child: const Text('Cancelar registro'),
                            ),
                          ],
                        ),
                      ],
                    ),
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
