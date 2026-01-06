import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../services/error_manager.dart';
import '../../widgets/error_banner.dart';
import '../../models/event_model.dart';
import '../../widgets/event_card.dart';

class AdminAllEventsScreen extends StatefulWidget {
  const AdminAllEventsScreen({Key? key}) : super(key: key);

  @override
  State<AdminAllEventsScreen> createState() => _AdminAllEventsScreenState();
}

class _AdminAllEventsScreenState extends State<AdminAllEventsScreen> {
  String _statusFilter =
      'todos'; // todos, pendientes, aprobados, rechazados, cancelados
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ErrorManager>().clearError(screenId: 'admin_all_events');
      final auth = context.read<AuthProvider>().currentUser;
      final eventProv = context.read<EventProvider>();

      if (auth != null) {
        eventProv.fetchAllEventsForAdmin(
          institucion: auth.institucion,
          escuela: auth.escuela,
        );
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  List<Event> _filterEvents(List<Event> events) {
    List<Event> filtered = events;

    // Filtro por estado
    if (_statusFilter != 'todos') {
      filtered = filtered.where((event) {
        switch (_statusFilter) {
          case 'pendientes':
            return event.estadoModeracion == 'pendiente' &&
                event.estado == 'activo';
          case 'aprobados':
            return event.estadoModeracion == 'aprobado' &&
                event.estado == 'activo';
          case 'rechazados':
            return event.estadoModeracion == 'rechazado';
          case 'cancelados':
            return event.estado == 'cancelado';
          default:
            return true;
        }
      }).toList();
    }

    // Filtro de búsqueda
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((event) {
        return event.titulo.toLowerCase().contains(query) ||
            event.descripcion.toLowerCase().contains(query);
      }).toList();
    }

    return filtered;
  }

  Widget _buildStatusBadge(Event event) {
    String text;
    Color bgColor;
    Color textColor;

    if (event.estado == 'cancelado') {
      text = 'Cancelado';
      bgColor = Colors.grey.shade200;
      textColor = Colors.grey.shade800;
    } else if (event.estadoModeracion == 'pendiente') {
      text = 'Pendiente';
      bgColor = Colors.orange.shade100;
      textColor = Colors.orange.shade800;
    } else if (event.estadoModeracion == 'aprobado') {
      text = 'Aprobado';
      bgColor = Colors.green.shade100;
      textColor = Colors.green.shade800;
    } else if (event.estadoModeracion == 'rechazado') {
      text = 'Rechazado';
      bgColor = Colors.red.shade100;
      textColor = Colors.red.shade800;
    } else {
      text = 'Desconocido';
      bgColor = Colors.grey.shade100;
      textColor = Colors.grey.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>().currentUser;

    if (auth == null || auth.rol != 'admin') {
      return const Scaffold(
        body: Center(child: Text('No tienes permisos para ver esta pantalla')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Todos los Eventos'), centerTitle: true),
      body: Consumer<EventProvider>(
        builder: (context, eventProvider, _) {
          return RefreshIndicator(
            onRefresh: () async {
              await context.read<EventProvider>().fetchAllEventsForAdmin(
                institucion: auth.institucion,
                escuela: auth.escuela,
              );
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // Error Banner
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: const ErrorBanner(screenId: 'admin_all_events'),
                  ),
                ),

                // Barra de búsqueda y filtros
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Búsqueda
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Buscar por título...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                            });
                          },
                        ),
                        const SizedBox(height: 16),

                        // Filtros por estado
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildFilterChip('Todos', 'todos'),
                              const SizedBox(width: 8),
                              _buildFilterChip('Pendientes', 'pendientes'),
                              const SizedBox(width: 8),
                              _buildFilterChip('Aprobados', 'aprobados'),
                              const SizedBox(width: 8),
                              _buildFilterChip('Rechazados', 'rechazados'),
                              const SizedBox(width: 8),
                              _buildFilterChip('Cancelados', 'cancelados'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                // Loading state
                if (eventProvider.isLoading)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  () {
                    final filteredEvents = _filterEvents(
                      eventProvider.allEventsForAdmin,
                    );

                    if (filteredEvents.isEmpty) {
                      return SliverFillRemaining(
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
                                'No se encontraron eventos',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.all(16.0),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final event = filteredEvents[index];

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: Stack(
                              children: [
                                EventCard(
                                  event: event,
                                  onTap: () {
                                    context.push('/event-detail/${event.id}');
                                  },
                                ),
                                // Badge de estado
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: _buildStatusBadge(event),
                                ),
                              ],
                            ),
                          );
                        }, childCount: filteredEvents.length),
                      ),
                    );
                  }(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _statusFilter == value;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _statusFilter = value;
        });
      },
      selectedColor: Colors.blue.shade100,
      checkmarkColor: Colors.blue.shade700,
      labelStyle: TextStyle(
        color: isSelected ? Colors.blue.shade700 : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}
