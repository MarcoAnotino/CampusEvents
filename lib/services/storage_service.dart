import 'package:shared_preferences/shared_preferences.dart';

/// Servicio para manejar el almacenamiento persistente de preferencias
class StorageService {
  static const String _keyRememberMe = 'remember_me';
  
  /// Guarda la preferencia de "Recordarme"
  Future<void> setRememberMe(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyRememberMe, value);
  }
  
  /// Obtiene la preferencia de "Recordarme"
  /// Retorna false si no existe la preferencia
  Future<bool> getRememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyRememberMe) ?? false;
  }
  
  /// Limpia la preferencia de "Recordarme"
  /// Se usa durante el logout
  Future<void> clearRememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyRememberMe);
  }
  
  /// Limpia todas las preferencias guardadas
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
