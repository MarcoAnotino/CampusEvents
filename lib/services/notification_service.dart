// lib/services/notification_service.dart

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io' show Platform;

/// Handler para notificaciones en background (top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Manejando mensaje en background: ${message.messageId}');
  // Aquí podrías procesar notificaciones en background si es necesario
}

class NotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Inicializar el servicio de notificaciones
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // 1. Configurar Local Notifications
      await _initializeLocalNotifications();

      // 2. Solicitar permisos
      final NotificationSettings settings =
          await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      print('Estado de permisos: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        print('Usuario denegó permisos de notificaciones');
        return;
      }

      // 3. Obtener y guardar token FCM
      await _saveFCMToken();

      // 4. Configurar listeners para token refresh
      FirebaseMessaging.instance.onTokenRefresh.listen(_onTokenRefresh);

      // 5. Configurar handlers de mensajes
      await _setupMessageHandlers();

      // 6. Configurar background handler
      FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler);

      _initialized = true;
      print('NotificationService inicializado correctamente');
    } catch (e) {
      print('Error inicializando NotificationService: $e');
    }
  }

  /// Inicializar Flutter Local Notifications
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Configurar canal de Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'campus_events_notifications',
      'Campus Events',
      description: 'Notificaciones de eventos del campus',
      importance: Importance.high,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Guardar token FCM en Firestore
  Future<void> _saveFCMToken() async {
    try {
      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        print('No hay usuario autenticado, no se puede guardar token');
        return;
      }

      final String? token = await _firebaseMessaging.getToken();
      if (token == null) {
        print('No se pudo obtener token FCM');
        return;
      }

      print('Token FCM obtenido: $token');

      // Guardar token en el array fcmTokens (usando arrayUnion para evitar duplicados)
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .set({
        'fcmTokens': FieldValue.arrayUnion([token]),
      }, SetOptions(merge: true));

      print('Token FCM guardado en Firestore');
    } catch (e) {
      print('Error guardando token FCM: $e');
    }
  }

  /// Callback cuando el token se refresca
  Future<void> _onTokenRefresh(String newToken) async {
    print('Token FCM actualizado: $newToken');
    await _saveFCMToken();
  }

  /// Configurar handlers de mensajes
  Future<void> _setupMessageHandlers() async {
    // Foreground: Mostrar notificación local
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Background/Terminated: Usuario toca la notificación
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationOpened);

    // Verificar si la app fue abierta desde una notificación
    final RemoteMessage? initialMessage =
        await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationOpened(initialMessage);
    }
  }

  /// Manejar mensaje en foreground
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    print('Mensaje recibido en foreground: ${message.notification?.title}');

    final notification = message.notification;
    if (notification == null) return;

    // Mostrar notificación local
    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'campus_events_notifications',
          'Campus Events',
          channelDescription: 'Notificaciones de eventos del campus',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data['eventId'],
    );
  }

  /// Manejar cuando el usuario toca una notificación
  void _handleNotificationOpened(RemoteMessage message) {
    print('Notificación abierta: ${message.data}');

    final String? eventId = message.data['eventId'];
    final String? type = message.data['type'];

    // Aquí puedes navegar a la pantalla correspondiente
    // Por ejemplo, si hay un eventId, navegar al detalle del evento
    print('Tipo: $type, EventId: $eventId');

    // TODO: Implementar navegación usando el router de la app
    // Ejemplo: navigatorKey.currentState?.pushNamed('/event/$eventId')
  }

  /// Callback cuando se toca una notificación local
  void _onNotificationTapped(NotificationResponse response) {
    print('Notificación local tocada: ${response.payload}');

    final String? eventId = response.payload;
    if (eventId != null) {
      // TODO: Navegar al detalle del evento
      print('Navegar al evento: $eventId');
    }
  }

  /// Obtener el token FCM actual
  Future<String?> getFCMToken() async {
    try {
      return await _firebaseMessaging.getToken();
    } catch (e) {
      print('Error obteniendo FCM token: $e');
      return null;
    }
  }

  /// Remover token FCM al cerrar sesión
  Future<void> removeCurrentToken() async {
    try {
      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final String? token = await _firebaseMessaging.getToken();
      if (token == null) return;

      // Remover el token del array
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .update({
        'fcmTokens': FieldValue.arrayRemove([token]),
      });

      print('Token FCM removido de Firestore');
    } catch (e) {
      print('Error removiendo token FCM: $e');
    }
  }

  /// Inicializar preferencias de notificación por defecto (si no existen)
  Future<void> initializeDefaultPreferences() async {
    try {
      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();

      if (!userDoc.exists) return;

      final data = userDoc.data();
      if (data?['notificationPrefs'] == null) {
        // Establecer preferencias por defecto
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .set({
          'notificationPrefs': {
            'confirmaciones': true,
            'recordatorios': true,
            'recordatorioTiempo': 24,
            'cambiosEvento': true,
            'nuevoRegistro': true,
            'nuevoEvento': true, // Para estudiantes: notif de nuevos eventos aprobados
          },
        }, SetOptions(merge: true));

        print('Preferencias de notificación inicializadas');
      }
    } catch (e) {
      print('Error inicializando preferencias: $e');
    }
  }
}
