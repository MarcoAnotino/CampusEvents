import 'package:flutter/material.dart';
import '../services/event_service.dart';
import '../services/registration_service.dart';
import '../models/event_model.dart';

class EventProvider extends ChangeNotifier {
  final EventService _eventService = EventService();
  final RegistrationService _registrationService = RegistrationService();

  List<Event> _events = [];
  List<Event> _userEvents = [];
  Event? _selectedEvent;
  bool _isLoading = false;
  String? _errorMessage;

  // Filtros de contexto (campus)
  String? _currentInstitution; // UNAM, IPN, UAM, etc.
  String? _currentSchool;      // ESCOM, FES Aragón, etc.

  List<Event> get events => _events;
  List<Event> get userEvents => _userEvents;
  Event? get selectedEvent => _selectedEvent;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get currentInstitution => _currentInstitution;
  String? get currentSchool => _currentSchool;

  /// Permite setear el campus actual desde fuera (por ejemplo, HomeScreen)
  void setCampusContext({
    required String? institution,
    required String? school,
  }) {
    _currentInstitution = institution;
    _currentSchool = school;
    notifyListeners();
  }

  // =========================
  // Obtener todos los eventos (por campus)
  // =========================
  Future<void> fetchAllEvents({
    String? institucion,
    String? escuela,
  }) async {
    _isLoading = true;
    _errorMessage = null;

    // Guardamos el contexto de campus si nos lo pasan
    _currentInstitution = institucion ?? _currentInstitution;
    _currentSchool = escuela ?? _currentSchool;

    notifyListeners();

    try {
      // 🔹 IMPORTANTE:
      // Aquí asumimos que EventService.getAllEvents soporta filtros opcionales
      // por institución / escuela. Debes agregarlos ahí también.
      _events = await _eventService.getAllEvents(
        institucion: _currentInstitution,
        escuela: _currentSchool,
      );

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // =========================
  // Obtener eventos del usuario (como organizador/asistente)
  // =========================
  Future<void> fetchUserEvents(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _userEvents = await _eventService.getUserEvents(userId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // =========================
  // Obtener evento por ID
  // =========================
  Future<void> fetchEventById(String eventId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _selectedEvent = await _eventService.getEventById(eventId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // =========================
  // Crear evento (idealmente amarrado al campus del organizador)
  // =========================
  Future<bool> createEvent({
    required String titulo,
    required String descripcion,
    required String categoria,
    required DateTime fecha,
    required String hora,
    required String ubicacion,
    required int capacidad,
    required String organizadorId,
    String? imagen,

    // 🔹 NUEVO: campus del evento
    String? institucion,
    String? escuela,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _eventService.createEvent(
        titulo: titulo,
        descripcion: descripcion,
        categoria: categoria,
        fecha: fecha,
        hora: hora,
        ubicacion: ubicacion,
        capacidad: capacidad,
        organizadorId: organizadorId,
        imagen: imagen,
        institucion: institucion ?? _currentInstitution,
        escuela: escuela ?? _currentSchool,
      );

      // Actualizar eventos del organizador
      await fetchUserEvents(organizadorId);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // =========================
  // Filtrar por categoría (respetando campus actual)
  // =========================
  Future<void> filterByCategory(String category) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (category == 'Todos') {
        // Si es "Todos", recarga solo por campus
        await fetchAllEvents();
        return;
      }

      // Aquí igual asumimos que tu service acepta filtros de campus
      _events = await _eventService.filterByCategory(
        category,
        institucion: _currentInstitution,
        escuela: _currentSchool,
      );

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // =========================
  // Cancelar evento (organizador)
  // =========================
  Future<void> cancelEvent(String eventId, {String? motivo}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _eventService.cancelEvent(eventId, motivo: motivo);

      // Si el evento cancelado es el que está seleccionado, recárgalo
      if (_selectedEvent != null && _selectedEvent!.id == eventId) {
        _selectedEvent = await _eventService.getEventById(eventId);
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow; // para que EventDetailScreen pueda mostrar SnackBar de error
    }
  }

  // =========================
  // Editar evento
  // =========================
  // =========================
  // Actualizar evento (organizador)
  // =========================
  Future<bool> updateEvent({
    required String eventId,
    required String titulo,
    required String descripcion,
    required DateTime fecha,
    required String hora,
    required String ubicacion,
    required int capacidad,
    String? imagen,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _eventService.updateEvent(
        eventId,
        titulo: titulo,
        descripcion: descripcion,
        fecha: fecha,
        hora: hora,
        ubicacion: ubicacion,
        capacidad: capacidad,
        imagen: imagen,
      );

      // Refrescamos el evento seleccionado
      _selectedEvent = await _eventService.getEventById(eventId);

      // Opcional: si quieres, también recargar la lista completa
      // y la lista de eventos del usuario (si hay contexto)
      if (_currentInstitution != null || _currentSchool != null) {
        _events = await _eventService.getAllEvents(
          institucion: _currentInstitution,
          escuela: _currentSchool,
        );
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }



  // =========================
  // Limpiar error
  // =========================
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
