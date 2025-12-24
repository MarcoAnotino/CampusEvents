import 'package:flutter/material.dart';
import '../services/registration_service.dart';
import '../services/event_service.dart';
import '../services/error_manager.dart';
import '../models/registration_model.dart';
import '../models/user_model.dart';
import '../models/app_error.dart';

class RegistrationProvider extends ChangeNotifier {
  final RegistrationService _registrationService = RegistrationService();
  final EventService _eventService = EventService();
  final ErrorManager _errorManager;

  List<Registration> _userRegistrations = [];
  bool _isLoading = false;

  // Constructor con ErrorManager inyectado
  RegistrationProvider(this._errorManager);

  List<Registration> get userRegistrations => _userRegistrations;
  bool get isLoading => _isLoading;

  // ========= Helpers internos =========
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _showError(AppError error, {required String screenId}) {
    _errorManager.showError(error, screenId: screenId);
  }

  // Obtener registros del usuario
  Future<void> fetchUserRegistrations(String userId) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'user_registrations');

    try {
      _userRegistrations =
      await _registrationService.getUserRegistrations(userId);
      _setLoading(false);
    } catch (e) {
      _showError(
        AppError.fromException(e, onRetry: () {
          fetchUserRegistrations(userId);
        }),
        screenId: 'user_registrations',
      );
      _setLoading(false);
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
    _setLoading(true);
    _errorManager.clearError(screenId: 'event_details');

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

      _setLoading(false);
      return true;
    } catch (e) {
      _showError(
        AppError.fromException(e, onRetry: () {
          registerToEvent(user, eventId);
        }),
        screenId: 'event_details',
      );
      _setLoading(false);
      return false;
    }
  }

  // Cancelar registro
  Future<bool> cancelRegistration(String userId, String eventId) async {
    _setLoading(true);
    _errorManager.clearError(screenId: 'event_details');

    try {
      final registrationId =
      await _registrationService.getRegistrationId(userId, eventId);

      if (registrationId != null) {
        await _registrationService.cancelRegistration(registrationId);
        await _eventService.decrementAttendees(eventId);
        await fetchUserRegistrations(userId);
      }

      _setLoading(false);
      return true;
    } catch (e) {
      _showError(
        AppError.fromException(e, onRetry: () {
          cancelRegistration(userId, eventId);
        }),
        screenId: 'event_details',
      );
      _setLoading(false);
      return false;
    }
  }
}