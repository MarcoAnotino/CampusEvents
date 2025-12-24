import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'config/routes.dart';
import 'providers/auth_provider.dart';
import 'providers/event_provider.dart';
import 'providers/registration_provider.dart';
import 'services/notification_service.dart';
import 'services/error_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar Firebase
  await Firebase.initializeApp();

  // Inicializar datos de locale para intl (fechas en es_ES)
  await initializeDateFormatting('es_ES', null);

  // Inicializar notificaciones
  final notificationService = NotificationService();
  await notificationService.initialize();

  runApp(const CampusEventsApp());
}

class CampusEventsApp extends StatelessWidget {
  const CampusEventsApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ErrorManager debe ser el primero para que esté disponible para otros providers
        ChangeNotifierProvider(create: (_) => ErrorManager()),
        ChangeNotifierProxyProvider<ErrorManager, AuthProvider>(
          create: (context) => AuthProvider(context.read<ErrorManager>()),
          update: (context, errorManager, previous) => 
              previous ?? AuthProvider(errorManager),
        ),
        ChangeNotifierProxyProvider<ErrorManager, EventProvider>(
          create: (context) => EventProvider(context.read<ErrorManager>()),
          update: (context, errorManager, previous) => 
              previous ?? EventProvider(errorManager),
        ),
        ChangeNotifierProxyProvider<ErrorManager, RegistrationProvider>(
          create: (context) => RegistrationProvider(context.read<ErrorManager>()),
          update: (context, errorManager, previous) => 
              previous ?? RegistrationProvider(errorManager),
        ),
      ],
      child: MaterialApp.router(
        title: 'CampusEvents',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.blue,
        ),
        routerConfig: appRoutes,
      ),
    );
  }
}
