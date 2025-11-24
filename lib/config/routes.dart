import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/events/event_detail_screen.dart';
import '../screens/profile/select_school_screen.dart';
import '../screens/events/create_event_screen.dart';
import '../screens/events/my_events_screen.dart';

final appRoutes = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeScreen(),
    ),

    GoRoute(
      path: '/select-school',
      builder: (context, state) => const SelectSchoolScreen(),
    ),

    // Detalle de evento (solo UNA vez)
    GoRoute(
      path: '/event-detail/:eventId',
      builder: (context, state) {
        final eventId = state.pathParameters['eventId']!;
        return EventDetailScreen(eventId: eventId);
      },
    ),

    // Crear evento (pantalla real)
    GoRoute(
      path: '/create-event',
      builder: (context, state) => const CreateEventScreen(),
    ),

    // Mis eventos (organizador)
    GoRoute(
      path: '/my-events',
      builder: (context, state) => const MyEventsScreen(),
    ),

    // Perfil (placeholder)
    GoRoute(
      path: '/profile',
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Mi Perfil')),
        body: const Center(
          child: Text('Pantalla de Perfil - Por implementar'),
        ),
      ),
    ),

    // Recuperar contraseña (placeholder)
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Recuperar Contraseña')),
        body: const Center(
          child: Text('Recuperar Contraseña - Por implementar'),
        ),
      ),
    ),
  ],
);
