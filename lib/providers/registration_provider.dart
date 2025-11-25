import 'package:flutter/material.dart';
import '../services/registration_service.dart';
import '../services/event_service.dart';
import '../models/registration_model.dart';
import '../models/user_model.dart';

class RegistrationProvider extends ChangeNotifier {
  final RegistrationService _registrationService = RegistrationService();
  final EventService _eventService = EventService();

  List<Registration> _userRegistrations = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Registration> get userRegistrations => _userRegistrations;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Obtener registros del usuario
  Future<void> fetchUserRegistrations(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _userRegistrations =
      await _registrationService.getUserRegistrations(userId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> isUserRegisteredToEvent(String userId, String eventId) async {
    try {
      final isRegistered = await _registrationService.isUserRegistered(
        userId,
        eventId,
      );
      return isRegistered;
    } catch (e) {
      print('Error verificando registro: $e');
      return false;
    }
  }

  // 🔹 Registrarse a evento con AppUser (para duplicar datos)
  Future<bool> registerToEvent(AppUser user, String eventId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _registrationService.registerToEvent(
        usuarioId: user.uid,
        eventoId: eventId,
        nombreUsuario: user.nombre,
        emailUsuario: user.email,
        institucionUsuario: user.institucion,
        escuelaUsuario: user.escuela,
        fotoUsuario: user.foto,
      );

      await _eventService.incrementAttendees(eventId);
      await fetchUserRegistrations(user.uid);

      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Cancelar registro
  Future<bool> cancelRegistration(String userId, String eventId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final registrationId =
      await _registrationService.getRegistrationId(userId, eventId);

      if (registrationId != null) {
        await _registrationService.cancelRegistration(registrationId);
        await _eventService.decrementAttendees(eventId);
        await fetchUserRegistrations(userId);
      }

      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Limpiar error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}