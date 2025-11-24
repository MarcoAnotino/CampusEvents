import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // Inicializar notificaciones
  Future<void> initialize() async {
    try {
      // Solicitar permiso (en iOS especialmente)
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      print('Permiso notificaciones: ${settings.authorizationStatus}');

      // Obtener token FCM
      final token = await _firebaseMessaging.getToken();
      print('FCM Token: $token');

      // Escuchar mensajes en foreground
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print('Mensaje recibido: ${message.notification?.title}');
        // Aquí luego conectamos con notificaciones locales
      });

      // Escuchar cuando se abre desde una notificación
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        print('Notificación presionada: ${message.data}');
        // Aquí podemos navegar según message.data['type'] o eventId, etc.
      });
    } catch (e) {
      print('Error inicializando notificaciones: $e');
    }
  }

  Future<String?> getFCMToken() async {
    try {
      return await _firebaseMessaging.getToken();
    } catch (e) {
      print('Error obteniendo FCM token: $e');
      return null;
    }
  }

  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      print('Suscrito a tópico: $topic');
    } catch (e) {
      print('Error suscribiéndose a tópico: $e');
    }
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      print('Desuscrito de tópico: $topic');
    } catch (e) {
      print('Error desuscribiéndose: $e');
    }
  }

  Future<void> subscribeToUserNotifications(String userId) async {
    try {
      await subscribeToTopic('user-$userId');
      await subscribeToTopic('events-new');
    } catch (e) {
      print('Error al suscribirse a notificaciones: $e');
    }
  }
}
