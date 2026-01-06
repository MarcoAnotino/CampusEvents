import 'package:flutter/material.dart';
import '../services/event_service.dart';
import '../services/registration_service.dart';
import '../services/error_manager.dart';
import '../models/event_model.dart';
import '../models/app_error.dart';

enum EventDateFilter { all, upcoming, thisWeek, thisMonth }

enum EventStatusFilter {
  all,
  availableOnly, // sólo eventos con cupo
  fullOnly, // sólo eventos llenos
  excludeCancelled, // excluir cancelados
}

class EventProvider extends ChangeNotifier {
  final EventService _eventService = EventService();
  final RegistrationService _registrationService = RegistrationService();
  final ErrorManager _errorManager;

  List<Event> _pendingEvents = [];
  List<Event> get pendingEvents => _pendingEvents;

  /// Lista de TODOS los eventos para el admin (sin filtrar por estado)
  List<Event> _allEventsForAdmin = [];
  List<Event> get allEventsForAdmin => _allEventsForAdmin;

  /// Lista base (lo que viene de Firestore para el campus / categoría actual)
  List<Event> _baseEvents = [];

  /// Lista final después de aplicar búsqueda + filtros
  List<Event> _events = [];

  List<Event> _userEvents = [];
  Event? _selectedEvent;
  bool _isLoading = false;

  // Constructor con ErrorManager inyectado
  EventProvider(this._errorManager);

  // Filtros de contexto (campus)
  String? _currentInstitution; // UNAM, IPN, UAM, etc.
  String? _currentSchool; // ESCOM, FES Aragón, etc.

  // Filtros de búsqueda y estado
  String _searchQuery = '';
  EventDateFilter _dateFilter = EventDateFilter.all;
  EventStatusFilter _statusFilter = EventStatusFilter.all;

  List<Event> get events => _events;
  List<Event> get userEvents => _userEvents;
  Event? get selectedEvent => _selectedEvent;
  bool get isLoading => _isLoading;

  String? get currentInstitution => _currentInstitution;
  String? get currentSchool => _currentSchool;

  EventDateFilter get dateFilter => _dateFilter;
  EventStatusFilter get statusFilter => _statusFilter;
  String get searchQuery => _searchQuery;

  /// Permite setear el campus actual desde fuera (por ejemplo, HomeScreen)
  void setCampusContext({
    required String? institution,
    required String? school,
  }) {
    _currentInstitution = institution;
    _currentSchool = school;
    notifyListeners();
  }

  // ========= Helpers internos =========
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _showError(AppError error, {required String screenId}) {
    _errorManager.showError(error, screenId: screenId);
  }

  // =========================
  // APLICAR BÚSQUEDA + FILTROS
  // =========================
  void _applyFilters() {
    List<Event> filtered = List<Event>.from(_baseEvents);
    final now = DateTime.now();

    // --- Búsqueda por texto (título / descripción / ubicación) ---
    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      filtered = filtered.where((e) {
        final titulo = e.titulo.toLowerCase();
        final desc = e.descripcion.toLowerCase();
        final ubic = e.ubicacion.toLowerCase();
        return titulo.contains(q) || desc.contains(q) || ubic.contains(q);
      }).toList();
    }

    // --- Filtro por fecha ---
    filtered = filtered.where((e) {
      switch (_dateFilter) {
        case EventDateFilter.all:
          return true;
        case EventDateFilter.upcoming:
          // eventos a partir de hoy
          return !e.fecha.isBefore(DateTime(now.year, now.month, now.day));
        case EventDateFilter.thisWeek:
          final today = DateTime(now.year, now.month, now.day);
          final in7Days = today.add(const Duration(days: 7));
          final eventDay = DateTime(e.fecha.year, e.fecha.month, e.fecha.day);
          return eventDay.isAfter(today.subtract(const Duration(days: 1))) &&
              eventDay.isBefore(in7Days.add(const Duration(days: 1)));
        case EventDateFilter.thisMonth:
          return e.fecha.year == now.year && e.fecha.month == now.month;
      }
    }).toList();

    // --- Filtro por estado/cupo ---
    filtered = filtered.where((e) {
      final isFull = e.asistentes >= e.capacidad;
      final isCancelled = e.estado == 'cancelado';

      switch (_statusFilter) {
        case EventStatusFilter.all:
          return true;
        case EventStatusFilter.availableOnly:
          return !isFull && !isCancelled;
        case EventStatusFilter.fullOnly:
          return isFull;
        case EventStatusFilter.excludeCancelled:
          return !isCancelled;
      }
    }).toList();

    _events = filtered;
  }

  // =========================
  // Setters de filtros
  // =========================
  void setSearchQuery(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  void setDateFilter(EventDateFilter filter) {
    _dateFilter = filter;
    _applyFilters();
    notifyListeners();
  }

  void setStatusFilter(EventStatusFilter filter) {
    _statusFilter = filter;
    _applyFilters();
    notifyListeners();
  }

  // =========================
  // Obtener todos los eventos (por campus)
  // =========================
  Future<void> fetchAllEvents({String? institucion, String? escuela}) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'home');

    // Guardamos el contexto de campus si nos lo pasan
    _currentInstitution = institucion ?? _currentInstitution;
    _currentSchool = escuela ?? _currentSchool;

    try {
      _baseEvents = await _eventService.getAllEvents(
        institucion: _currentInstitution,
        escuela: _currentSchool,
      );

      _applyFilters();
      _setLoading(false);
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            fetchAllEvents(institucion: institucion, escuela: escuela);
          },
        ),
        screenId: 'home',
      );
      _setLoading(false);
    }
  }

  // =========================
  // Obtener eventos del usuario (organizador)
  // =========================
  Future<void> fetchUserEvents(String userId) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'user_events');

    try {
      _userEvents = await _eventService.getUserEvents(userId);
      _setLoading(false);
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            fetchUserEvents(userId);
          },
        ),
        screenId: 'user_events',
      );
      _setLoading(false);
    }
  }

  // =========================
  // Obtener evento por ID
  // =========================
  Future<void> fetchEventById(String eventId) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'event_details');

    try {
      _selectedEvent = await _eventService.getEventById(eventId);
      _setLoading(false);
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            fetchEventById(eventId);
          },
        ),
        screenId: 'event_details',
      );
      _setLoading(false);
    }
  }

  // =========================
  // Crear evento
  // =========================
  Future<bool> createEvent({
    required String titulo,
    required String descripcion,
    required String categoria,
    required DateTime fecha,
    required String hora,
    String? horaFin,
    required String ubicacion,
    required int capacidad,
    required String organizadorId,
    String? imagen,
    String? institucion,
    String? escuela,
  }) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'create_event');

    try {
      await _eventService.createEvent(
        titulo: titulo,
        descripcion: descripcion,
        categoria: categoria,
        fecha: fecha,
        hora: hora,
        horaFin: horaFin,
        ubicacion: ubicacion,
        capacidad: capacidad,
        organizadorId: organizadorId,
        imagen: imagen,
        institucion: institucion ?? _currentInstitution,
        escuela: escuela ?? _currentSchool,
      );

      // Actualizar eventos del organizador
      await fetchUserEvents(organizadorId);

      // Y refrescar el feed general también
      await fetchAllEvents();

      _setLoading(false);
      return true;
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            createEvent(
              titulo: titulo,
              descripcion: descripcion,
              categoria: categoria,
              fecha: fecha,
              hora: hora,
              horaFin: horaFin,
              ubicacion: ubicacion,
              capacidad: capacidad,
              organizadorId: organizadorId,
              imagen: imagen,
              institucion: institucion,
              escuela: escuela,
            );
          },
        ),
        screenId: 'create_event',
      );
      _setLoading(false);
      return false;
    }
  }

  // =========================
  // Filtrar por categoría (respetando campus actual)
  // =========================
  Future<void> filterByCategory(String category) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'home');

    try {
      if (category == 'Todos') {
        // Recarga solo por campus
        await fetchAllEvents();
        return;
      }

      _baseEvents = await _eventService.filterByCategory(
        category,
        institucion: _currentInstitution,
        escuela: _currentSchool,
      );

      _applyFilters();
      _setLoading(false);
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            filterByCategory(category);
          },
        ),
        screenId: 'home',
      );
      _setLoading(false);
    }
  }

  // =========================
  // Cancelar evento (organizador)
  // =========================
  Future<void> cancelEvent(String eventId, {String? motivo}) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'event_details');

    try {
      await _eventService.cancelEvent(eventId, motivo: motivo);

      // Refrescar evento seleccionado
      if (_selectedEvent != null && _selectedEvent!.id == eventId) {
        _selectedEvent = await _eventService.getEventById(eventId);
      }

      // Refrescar feed
      await fetchAllEvents();

      _setLoading(false);
    } catch (e) {
      _showError(AppError.fromException(e), screenId: 'event_details');
      _setLoading(false);
      rethrow;
    }
  }

  // =========================
  // Actualizar evento (organizador)
  // =========================
  Future<bool> updateEvent({
    required String eventId,
    required String titulo,
    required String descripcion,
    required DateTime fecha,
    required String hora,
    String? horaFin,
    required String ubicacion,
    required int capacidad,
    String? imagen,
  }) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'edit_event');

    try {
      await _eventService.updateEvent(
        eventId,
        titulo: titulo,
        descripcion: descripcion,
        fecha: fecha,
        horaFin: horaFin,
        hora: hora,
        ubicacion: ubicacion,
        capacidad: capacidad,
        imagen: imagen,
      );

      _selectedEvent = await _eventService.getEventById(eventId);

      // Refrescar feed para que se vea el cambio
      await fetchAllEvents();

      _setLoading(false);
      return true;
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            updateEvent(
              eventId: eventId,
              titulo: titulo,
              descripcion: descripcion,
              fecha: fecha,
              hora: hora,
              horaFin: horaFin,
              ubicacion: ubicacion,
              capacidad: capacidad,
              imagen: imagen,
            );
          },
        ),
        screenId: 'edit_event',
      );
      _setLoading(false);
      return false;
    }
  }

  Future<void> fetchPendingEventsForAdmin({
    String? institucion,
    String? escuela,
  }) async {
    try {
      _setLoading(true);
      _errorManager.clearError(screenId: 'admin_events');

      final events = await _eventService.getPendingEvents(
        institucion: institucion ?? _currentInstitution,
        escuela: escuela ?? _currentSchool,
      );

      _pendingEvents = events;
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            fetchPendingEventsForAdmin(
              institucion: institucion,
              escuela: escuela,
            );
          },
        ),
        screenId: 'admin_events',
      );
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> approveEventAsAdmin({
    required String eventId,
    required String adminId,
  }) async {
    try {
      _setLoading(true);
      _errorManager.clearError(screenId: 'admin_events');

      await _eventService.approveEvent(eventId: eventId, adminId: adminId);

      // Actualizar lista local de pendientes
      _pendingEvents.removeWhere((e) => e.id == eventId);

      // Si el evento actual estaba seleccionado, refrescarlo
      if (_selectedEvent != null && _selectedEvent!.id == eventId) {
        final updated = await _eventService.getEventById(eventId);
        _selectedEvent = updated;
      }

      _setLoading(false);
      return true;
    } catch (e) {
      _showError(AppError.fromException(e), screenId: 'admin_events');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> rejectEventAsAdmin({
    required String eventId,
    required String adminId,
    String? motivo,
  }) async {
    try {
      _setLoading(true);
      _errorManager.clearError(screenId: 'admin_events');

      await _eventService.rejectEvent(
        eventId: eventId,
        adminId: adminId,
        motivo: motivo,
      );

      _pendingEvents.removeWhere((e) => e.id == eventId);

      if (_selectedEvent != null && _selectedEvent!.id == eventId) {
        final updated = await _eventService.getEventById(eventId);
        _selectedEvent = updated;
      }

      _setLoading(false);
      return true;
    } catch (e) {
      _showError(AppError.fromException(e), screenId: 'admin_events');
      _setLoading(false);
      return false;
    }
  }

  // =========================
  // Eliminar evento (para eventos rechazados y cancelados)
  // =========================
  Future<bool> deleteEvent(String eventId) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'user_events');

    try {
      await _eventService.deleteEvent(eventId);

      // Eliminar de la lista local de userEvents
      _userEvents.removeWhere((e) => e.id == eventId);

      _setLoading(false);
      return true;
    } catch (e) {
      _showError(AppError.fromException(e), screenId: 'user_events');
      _setLoading(false);
      return false;
    }
  }

  // =========================
  // Obtener TODOS los eventos para admin (sin filtrar por aprobado)
  // =========================
  Future<void> fetchAllEventsForAdmin({
    String? institucion,
    String? escuela,
  }) async {
    try {
      _setLoading(true);
      _errorManager.clearError(screenId: 'admin_all_events');

      final events = await _eventService.getAllEventsForAdmin(
        institucion: institucion ?? _currentInstitution,
        escuela: escuela ?? _currentSchool,
      );

      _allEventsForAdmin = events;
    } catch (e) {
      _showError(
        AppError.fromException(
          e,
          onRetry: () {
            fetchAllEventsForAdmin(institucion: institucion, escuela: escuela);
          },
        ),
        screenId: 'admin_all_events',
      );
    } finally {
      _setLoading(false);
    }
  }
}
