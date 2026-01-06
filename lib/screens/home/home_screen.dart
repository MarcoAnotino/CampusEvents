import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../widgets/event_card.dart';
import '../../data/institutions.dart';
import '../../models/user_model.dart';

import '../../services/registration_service.dart';
import '../../models/registration_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCategory = 'Todos';
  final List<String> _categories = [
    'Todos',
    'Académico',
    'Deportivo',
    'Cultural',
    'Social',
  ];

  final _regService = RegistrationService();
  Set<String> _registeredEventIds = {};
  bool _isLoadingRegistrations = false;

  // filtros locales para reflejar selección en UI
  EventDateFilter _selectedDateFilter = EventDateFilter.all;
  EventStatusFilter _selectedStatusFilter = EventStatusFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>().currentUser;
      final eventProvider = context.read<EventProvider>();

      // setear contexto de campus
      eventProvider.setCampusContext(
        institution: auth?.institucion,
        school: auth?.escuela,
      );

      // cargar eventos solo de ese campus
      await eventProvider.fetchAllEvents();

      // si hay usuario, cargar en qué eventos está registrado
      if (auth != null) {
        await _loadUserRegistrations(auth.uid);
      }
    });
  }

  Future<void> _refreshEvents() async {
    final auth = context.read<AuthProvider>().currentUser;
    final eventProvider = context.read<EventProvider>();

    eventProvider.setCampusContext(
      institution: auth?.institucion,
      school: auth?.escuela,
    );

    await eventProvider.fetchAllEvents();
  }

  Future<void> _loadUserRegistrations(String userId) async {
    setState(() {
      _isLoadingRegistrations = true;
    });

    try {
      final List<Registration> regs = await _regService.getUserRegistrations(
        userId,
      );

      setState(() {
        _registeredEventIds = regs.map((r) => r.eventoId).toSet();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRegistrations = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CampusEvents'),
        centerTitle: true,
        elevation: 0,
        actions: [
          Consumer<AuthProvider>(
            builder: (context, authProvider, _) {
              final user = authProvider.currentUser;

              if (user == null) return const SizedBox.shrink();

              // Organizador → botón "Mis eventos"
              if (user.rol == 'organizador') {
                return IconButton(
                  icon: const Icon(Icons.event_note),
                  tooltip: 'Mis eventos',
                  onPressed: () {
                    context.push('/my-events');
                  },
                );
              }

              // Admin → menú de opciones de administración
              if (user.rol == 'admin') {
                return PopupMenuButton<String>(
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  tooltip: 'Panel de administración',
                  onSelected: (value) {
                    if (value == 'events') {
                      context.push('/admin-pending-events');
                    } else if (value == 'organizers') {
                      context.push('/admin-pending-organizers');
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'events',
                      child: Row(
                        children: [
                          Icon(Icons.event_note),
                          SizedBox(width: 12),
                          Text('Eventos Pendientes'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'organizers',
                      child: Row(
                        children: [
                          Icon(Icons.people_outline),
                          SizedBox(width: 12),
                          Text('Organizadores Pendientes'),
                        ],
                      ),
                    ),
                  ],
                );
              }

              // Estudiante u otro rol → nada extra
              return const SizedBox.shrink();
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_outlined),
            onPressed: () {
              context.push('/profile');
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              context.read<AuthProvider>().logout();
              context.go('/login');
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshEvents,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // ====== HEADER DE CAMPUS ======
              if (user != null) _buildCampusHeader(context, user),

              // ====== SEARCH BAR ======
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Buscar eventos en tu campus...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                  onChanged: (value) {
                    context.read<EventProvider>().setSearchQuery(value);
                  },
                  onSubmitted: (value) {
                    context.read<EventProvider>().setSearchQuery(value);
                  },
                ),
              ),

              // ====== CATEGORY FILTER ======
              // ====== CATEGORY FILTER ======
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: SizedBox(
                  height: 50,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      final isSelected = _selectedCategory == category;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: FilterChip(
                          label: Text(category),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = category;
                            });

                            if (category == 'Todos') {
                              context.read<EventProvider>().fetchAllEvents();
                            } else {
                              context.read<EventProvider>().filterByCategory(
                                category,
                              );
                            }
                          },
                          backgroundColor: Colors.grey.shade200,
                          selectedColor: Colors.blue.shade700,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // ====== EXTRA FILTERS: FECHA + ESTADO ======
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    // Filtro de fecha
                    Expanded(
                      child: DropdownButtonFormField<EventDateFilter>(
                        value: _selectedDateFilter,
                        decoration: InputDecoration(
                          labelText: 'Fecha',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: EventDateFilter.all,
                            child: Text('Todos'),
                          ),
                          DropdownMenuItem(
                            value: EventDateFilter.upcoming,
                            child: Text('Próximos'),
                          ),
                          DropdownMenuItem(
                            value: EventDateFilter.thisWeek,
                            child: Text('Esta semana'),
                          ),
                          DropdownMenuItem(
                            value: EventDateFilter.thisMonth,
                            child: Text('Este mes'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _selectedDateFilter = value;
                          });
                          context.read<EventProvider>().setDateFilter(value);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Filtro de estado
                    Expanded(
                      child: DropdownButtonFormField<EventStatusFilter>(
                        value: _selectedStatusFilter,
                        decoration: InputDecoration(
                          labelText: 'Estado',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: EventStatusFilter.all,
                            child: Text('Todos'),
                          ),
                          DropdownMenuItem(
                            value: EventStatusFilter.availableOnly,
                            child: Text('Con cupo'),
                          ),
                          DropdownMenuItem(
                            value: EventStatusFilter.fullOnly,
                            child: Text('Llenos'),
                          ),
                          DropdownMenuItem(
                            value: EventStatusFilter.excludeCancelled,
                            child: Text('Sin cancelados'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _selectedStatusFilter = value;
                          });
                          context.read<EventProvider>().setStatusFilter(value);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ====== EVENTS LIST ======
              Consumer<EventProvider>(
                builder: (context, eventProvider, _) {
                  if (eventProvider.isLoading) {
                    return const SizedBox(
                      height: 400,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (eventProvider.events.isEmpty) {
                    return SizedBox(
                      height: 400,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.event_busy,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No hay eventos disponibles',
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

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        ...eventProvider.events.map(
                          (event) => Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: EventCard(
                              event: event,
                              isRegistered: _registeredEventIds.contains(
                                event.id,
                              ),
                              onTap: () {
                                final eventProv = context.read<EventProvider>();
                                final auth = context
                                    .read<AuthProvider>()
                                    .currentUser;

                                context.push('/event-detail/${event.id}').then((
                                  _,
                                ) {
                                  eventProv.fetchAllEvents(
                                    institucion: auth?.institucion,
                                    escuela: auth?.escuela,
                                  );
                                  if (auth != null) {
                                    _loadUserRegistrations(auth.uid);
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      floatingActionButton: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          if (authProvider.currentUser?.rol == 'organizador') {
            return FloatingActionButton(
              onPressed: () {
                context.push('/create-event');
              },
              backgroundColor: Colors.blue.shade700,
              child: const Icon(Icons.add, color: Colors.white),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  /// Header con info de campus: logo escuela + institución + saludo
  Widget _buildCampusHeader(BuildContext context, AppUser user) {
    final institucion = user.institucion;
    final escuela = user.escuela;

    // Buscar SchoolInfo para sacar el logo
    SchoolInfo? schoolInfo;
    if (institucion != null && escuela != null) {
      final schools = schoolsByInstitution[institucion] ?? [];
      for (final s in schools) {
        if (s.name == escuela) {
          schoolInfo = s;
          break;
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Logo de la escuela / inicial
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: (user.foto != null && user.foto!.isNotEmpty)
                      ? Image.network(
                          user.foto!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            // Si falla la carga de la foto, mostrar logo de escuela
                            return schoolInfo?.logoAsset != null
                                ? Image.asset(
                                    schoolInfo!.logoAsset,
                                    fit: BoxFit.contain,
                                  )
                                : Center(
                                    child: Text(
                                      (escuela ?? 'C')[0],
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  );
                          },
                        )
                      : (schoolInfo?.logoAsset != null
                            ? Image.asset(
                                schoolInfo!.logoAsset,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  // fallback: inicial
                                  return Center(
                                    child: Text(
                                      (escuela ?? 'C')[0],
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  );
                                },
                              )
                            : Center(
                                child: Text(
                                  (escuela ?? 'C')[0],
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )),
                ),
              ),
              const SizedBox(width: 12),

              // Texto: Hola + escuela + institución
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hola, ${user.nombre.split(' ').first}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      escuela ?? 'Selecciona tu escuela',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      institucion != null ? 'Institución: $institucion' : '',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),

              // Chip de campus
              if (escuela != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_city, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Mi campus',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
