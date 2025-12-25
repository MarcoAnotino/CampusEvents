import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../services/error_manager.dart';
import '../../widgets/error_banner.dart';
import '../../models/event_model.dart';
import '../../widgets/event_card.dart';

class AdminPendingEventsScreen extends StatefulWidget {
  const AdminPendingEventsScreen({Key? key}) : super(key: key);

  @override
  State<AdminPendingEventsScreen> createState() =>
      _AdminPendingEventsScreenState();
}

class _AdminPendingEventsScreenState extends State<AdminPendingEventsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ErrorManager>().clearError(screenId: 'admin_events');
      final auth = context.read<AuthProvider>().currentUser;
      final eventProv = context.read<EventProvider>();

      if (auth != null) {
        eventProv.fetchPendingEventsForAdmin(
          institucion: auth.institucion,
          escuela: auth.escuela,
        );
      }
    });
  }

  @override
  void dispose() {
    // No accedemos a context en dispose, ErrorManager se limpiará automáticamente
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>().currentUser;

    if (auth == null || auth.rol != 'admin') {
      return const Scaffold(
        body: Center(
          child: Text('No tienes permisos para ver esta pantalla'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Eventos pendientes'),
        centerTitle: true,
      ),
      body: Consumer<EventProvider>(
        builder: (context, eventProvider, _) {
          return RefreshIndicator(
            onRefresh: () async {
              if (auth != null) {
                await context.read<EventProvider>().fetchPendingEventsForAdmin(
                  institucion: auth.institucion,
                  escuela: auth.escuela,
                );
              }
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (eventProvider.isLoading)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: const ErrorBanner(screenId: 'admin_events'),
                    ),
                  ),
                if (!eventProvider.isLoading && eventProvider.pendingEvents.isEmpty)
                  SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No hay eventos pendientes por aprobar.',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(16.0),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final event = eventProvider.pendingEvents[index];

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                EventCard(
                                  event: event,
                                  onTap: () {
                                    context.push('/event-detail/${event.id}');
                                  },
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () async {
                                          final motivoController =
                                              TextEditingController();

                                          final confirmed =
                                              await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              title: const Text(
                                                  'Rechazar evento'),
                                              content: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '¿Seguro que deseas rechazar "${event.titulo}"?',
                                                  ),
                                                  const SizedBox(height: 8),
                                                  TextField(
                                                    controller:
                                                        motivoController,
                                                    decoration:
                                                        const InputDecoration(
                                                      labelText:
                                                          'Motivo (opcional)',
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.of(ctx)
                                                          .pop(false),
                                                  child: const Text('Cancelar'),
                                                ),
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.of(ctx)
                                                          .pop(true),
                                                  child: const Text('Rechazar'),
                                                ),
                                              ],
                                            ),
                                          );

                                          if (confirmed != true) return;

                                          final success = await context
                                              .read<EventProvider>()
                                              .rejectEventAsAdmin(
                                                eventId: event.id,
                                                adminId: auth!.uid,
                                                motivo: motivoController.text
                                                        .trim()
                                                        .isEmpty
                                                    ? null
                                                    : motivoController.text
                                                        .trim(),
                                              );

                                          if (!mounted) return;

                                          if (success) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content:
                                                    Text('Evento rechazado'),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                          }
                                        },
                                        icon: const Icon(Icons.close),
                                        label: const Text('Rechazar'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.red.shade700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () async {
                                          final success = await context
                                              .read<EventProvider>()
                                              .approveEventAsAdmin(
                                                eventId: event.id,
                                                adminId: auth!.uid,
                                              );

                                          if (!mounted) return;

                                          if (success) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text('Evento aprobado'),
                                                backgroundColor: Colors.green,
                                              ),
                                            );
                                          }
                                        },
                                        icon: const Icon(Icons.check),
                                        label: const Text('Aprobar'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                        childCount: eventProvider.pendingEvents.length,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
