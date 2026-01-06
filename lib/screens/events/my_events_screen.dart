import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../services/error_manager.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/event_card.dart';

class MyEventsScreen extends StatefulWidget {
  const MyEventsScreen({Key? key}) : super(key: key);

  @override
  State<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends State<MyEventsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ErrorManager>().clearError(screenId: 'user_events');
      final authProvider = context.read<AuthProvider>();
      if (authProvider.currentUser != null) {
        context.read<EventProvider>().fetchUserEvents(
          authProvider.currentUser!.uid,
        );
      }
    });
  }

  @override
  void dispose() {
    // No accedemos a context en dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Eventos'),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.home_outlined),
            onPressed: () {
              context.go('/home');
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              context.push('/create-event');
            },
          ),
        ],
      ),

      body: Consumer<EventProvider>(
        builder: (context, eventProvider, _) {
          if (eventProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          // Display error using ErrorBanner
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const ErrorBanner(screenId: 'user_events'),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    final auth = context.read<AuthProvider>().currentUser;
                    if (auth != null) {
                      eventProvider.fetchUserEvents(auth.uid);
                    }
                  },
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  label: const Text(
                    'Reintentar',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                  ),
                ),
              ],
            ),
          );

          if (eventProvider.userEvents.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_busy, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'No tienes eventos creados',
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      context.push('/create-event');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                    ),
                    child: const Text('Crear Evento', style: TextStyle(color: Colors.white),),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              final auth = context.read<AuthProvider>().currentUser;
              if (auth != null) {
                await eventProvider.fetchUserEvents(auth.uid);
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    ...eventProvider.userEvents.map(
                      (event) => Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Stack(
                          children: [
                            EventCard(
                              event: event,
                              onTap: () {
                                context.push('/event-detail/${event.id}');
                              },
                            ),

                            // 🔹 Badge de moderación
                            if (!event.aprobado &&
                                (event.estadoModeracion == 'pendiente' ||
                                    event.estadoModeracion == null))
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Pendiente de aprobación',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.orange.shade800,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            if (event.estadoModeracion == 'rechazado')
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade100,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Rechazado',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.red.shade800,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: PopupMenuButton(
                                itemBuilder: (context) {
                                  final isRejected =
                                      event.estadoModeracion == 'rechazado';
                                  final isCancelled =
                                      event.estado == 'cancelado';
                                  final canDelete = isRejected || isCancelled;

                                  return [
                                    if (!canDelete) ...[
                                      PopupMenuItem(
                                        child: const Text('Editar'),
                                        onTap: () {
                                          Future.microtask(() {
                                            context.push(
                                              '/edit-event/${event.id}',
                                            );
                                          });
                                        },
                                      ),
                                      PopupMenuItem(
                                        child: const Text('Ver Asistentes'),
                                        onTap: () {
                                          Future.microtask(() {
                                            context.push(
                                              '/event-attendees/${event.id}',
                                            );
                                          });
                                        },
                                      ),
                                      PopupMenuItem(
                                        child: const Text('Cancelar Evento'),
                                        onTap: () {
                                          Future.microtask(() {
                                            _showCancelDialog(
                                              context,
                                              event.id,
                                            );
                                          });
                                        },
                                      ),
                                    ],
                                    // Opción de eliminar para eventos rechazados O cancelados
                                    if (canDelete)
                                      PopupMenuItem(
                                        child: const Row(
                                          children: [
                                            Icon(
                                              Icons.delete_outline,
                                              color: Colors.red,
                                              size: 20,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              'Eliminar',
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                        onTap: () {
                                          Future.microtask(() {
                                            _showDeleteDialog(
                                              context,
                                              event.id,
                                              isRejected
                                                  ? event.motivoRechazo
                                                  : null,
                                              isCancelled,
                                            );
                                          });
                                        },
                                      ),
                                  ];
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.all(8.0),
                                    child: Icon(Icons.more_vert),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showCancelDialog(BuildContext context, String eventId) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Cancelar Evento'),
          content: const Text(
            '¿Estás seguro de que deseas cancelar este evento? '
            'Los estudiantes ya no podrán registrarse.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();

                final eventProvider = context.read<EventProvider>();
                final auth = context.read<AuthProvider>().currentUser;

                try {
                  await eventProvider.cancelEvent(eventId);

                  // Recargar la lista de "Mis eventos"
                  if (auth != null) {
                    await eventProvider.fetchUserEvents(auth.uid);
                  }

                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Evento cancelado correctamente'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error al cancelar el evento: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Sí, Cancelar'),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    String eventId,
    String? motivoRechazo,
    bool isCancelled,
  ) {
    final String title = isCancelled
        ? 'Eliminar Evento Cancelado'
        : 'Eliminar Evento Rechazado';
    final String message = isCancelled
        ? '¿Estás seguro de que deseas eliminar este evento cancelado? Esta acción no se puede deshacer.'
        : '¿Estás seguro de que deseas eliminar este evento? Esta acción no se puede deshacer.';

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              if (!isCancelled &&
                  motivoRechazo != null &&
                  motivoRechazo.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Motivo del rechazo:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        motivoRechazo,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();

                final eventProvider = context.read<EventProvider>();
                final auth = context.read<AuthProvider>().currentUser;

                try {
                  final success = await eventProvider.deleteEvent(eventId);

                  if (!mounted) return;

                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Evento eliminado correctamente'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error al eliminar el evento: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text(
                'Eliminar',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }
}
