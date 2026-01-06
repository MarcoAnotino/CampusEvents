import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/verify_email_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/auth/pending_approval_screen.dart';

import '../screens/home/home_screen.dart';

import '../screens/events/event_detail_screen.dart';
import '../screens/events/create_event_screen.dart';
import '../screens/events/my_events_screen.dart';
import '../screens/events/event_attendees_screen.dart';
import '../screens/events/edit_event_screen.dart';
import '../screens/events/my_registrations_screen.dart';

import '../screens/profile/select_school_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/edit_profile_screen.dart';

import '../screens/admin/admin_pending_events_screen.dart';
import '../screens/admin/admin_pending_organizers_screen.dart';
import '../screens/admin/admin_all_events_screen.dart';
import '../screens/admin/admin_approved_organizers_screen.dart';

import '../screens/settings/notification_preferences_screen.dart';

final appRoutes = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/verify-email',
      builder: (context, state) => const VerifyEmailScreen(),
    ),
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),

    // Detalle de evento
    GoRoute(
      path: '/event-detail/:eventId',
      builder: (context, state) {
        final eventId = state.pathParameters['eventId']!;
        return EventDetailScreen(eventId: eventId);
      },
    ),

    // Crear evento (organizador)
    GoRoute(
      path: '/create-event',
      builder: (context, state) => const CreateEventScreen(),
    ),

    // Mis eventos (organizador)
    GoRoute(
      path: '/my-events',
      builder: (context, state) => const MyEventsScreen(),
    ),

    // Ver asistentes de evento (placeholder por ahora)
    GoRoute(
      path: '/event-attendees/:eventId',
      builder: (context, state) {
        final eventId = state.pathParameters['eventId']!;
        return EventAttendeesScreen(eventId: eventId);
      },
    ),

    // Editar eventos
    GoRoute(
      path: '/edit-event/:eventId',
      builder: (context, state) {
        final eventId = state.pathParameters['eventId']!;
        return EditEventScreen(eventId: eventId);
      },
    ),

    GoRoute(
      path: '/my-registrations',
      builder: (context, state) => const MyRegistrationsScreen(),
    ),

    // Perfil principal
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    // Editar perfil
    GoRoute(
      path: '/edit-profile',
      builder: (context, state) => const EditProfileScreen(),
    ),

    // Recuperar contraseña
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),

    // Selección de escuela (si la usas aparte)
    GoRoute(
      path: '/select-school',
      builder: (context, state) => const SelectSchoolScreen(),
    ),

    GoRoute(
      path: '/admin-pending-events',
      builder: (context, state) => const AdminPendingEventsScreen(),
    ),

    GoRoute(
      path: '/pending-approval',
      builder: (context, state) => const PendingApprovalScreen(),
    ),

    GoRoute(
      path: '/admin-pending-organizers',
      builder: (context, state) => const AdminPendingOrganizersScreen(),
    ),

    GoRoute(
      path: '/admin-approved-organizers',
      builder: (context, state) => const AdminApprovedOrganizersScreen(),
    ),

    GoRoute(
      path: '/notification-preferences',
      builder: (context, state) => const NotificationPreferencesScreen(),
    ),

    GoRoute(
      path: '/admin-all-events',
      builder: (context, state) => const AdminAllEventsScreen(),
    ),
  ],
);
