import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../providers/registration_provider.dart';
import '../../services/error_manager.dart';
import '../../widgets/error_banner.dart';
import '../../models/event_model.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  bool _isRegistered = false;
  bool _checkingRegistration = true;

  bool hasValidImage(String? url) {
    if (url == null) return false;
    final t = url.trim();
    if (t.isEmpty) return false;
    if (t.toLowerCase() == 'null') return false;
    return true;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ErrorManager>().clearError(screenId: 'event_details');
      _loadEventAndCheckRegistration();
    });
  }

  @override
  void dispose() {
    // No accedemos a context en dispose
    super.dispose();
  }

  Future<void> _loadEventAndCheckRegistration() async {
    final eventProvider = context.read<EventProvider>();
    final authProvider = context.read<AuthProvider>();
    final registrationProvider = context.read<RegistrationProvider>();

    await eventProvider.fetchEventById(widget.eventId);

    bool isRegistered = false;

    if (authProvider.currentUser != null) {
      isRegistered = await registrationProvider.isUserRegisteredToEvent(
        authProvider.currentUser!.uid,
        widget.eventId,
      );
    }

    if (!mounted) return;

    setState(() {
      _isRegistered = isRegistered;
      _checkingRegistration = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<EventProvider>(
        builder: (context, eventProvider, _) {
          if (eventProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (eventProvider.selectedEvent == null) {
            return const Center(child: Text('Evento no encontrado'));
          }

          final Event event = eventProvider.selectedEvent!;
          final dateFormat = DateFormat('EEEE, d MMMM yyyy', 'es_ES');
          final capacityPercentage = event.capacidad > 0
              ? event.asistentes / event.capacidad
              : 0.0;

          final isFull = event.asistentes >= event.capacidad;
          final auth = context.watch<AuthProvider>().currentUser;
          final bool isEventCreator =
              auth != null && auth.uid == event.organizadorId;
          final bool isAnyOrganizer = auth != null && auth.rol == 'organizador';
          final bool isCancelled = event.estado == 'cancelado';
          final bool isAdmin = auth?.rol == 'admin';

          final bool isRejected =
              !event.aprobado && event.estadoModeracion == 'rechazado';

          final bool isPendingModeration =
              !event.aprobado &&
              (event.estadoModeracion == 'pendiente' ||
                  event.estadoModeracion == null);

          final horaTexto = (event.horaFin != null && event.horaFin!.isNotEmpty)
              ? '${event.hora} - ${event.horaFin}'
              : event.hora;

          // Helper to combine date and time string
          DateTime parseDateTime(DateTime date, String timeStr) {
            try {
              final parts = timeStr.split(':');
              final hour = int.parse(parts[0]);
              final minute = int.parse(parts[1]);
              return DateTime(date.year, date.month, date.day, hour, minute);
            } catch (_) {
              return date;
            }
          }

          final now = DateTime.now();
          final eventStart = parseDateTime(event.fecha, event.hora);

          DateTime eventEnd;
          if (event.horaFin != null && event.horaFin!.isNotEmpty) {
            eventEnd = parseDateTime(event.fecha, event.horaFin!);
          } else {
            // Fallback: assumir duración de 2 horas si no hay hora fin
            eventEnd = eventStart.add(const Duration(hours: 2));
          }

          // Logic
          final isRegistrationClosed = now.isAfter(eventStart);
          final isEventEnded = now.isAfter(eventEnd);

          return CustomScrollView(
            slivers: [
              // App Bar con imagen
              SliverAppBar(
                expandedHeight: 250,
                pinned: true,
                title: Text(
                  event.titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    color: Colors.blue.shade100,
                    child: hasValidImage(event.imagen)
                        ? Image.network(
                            event.imagen!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                Icons.image_not_supported,
                                size: 100,
                                color: Colors.blue.shade300,
                              );
                            },
                          )
                        : Icon(
                            Icons.image_not_supported,
                            size: 100,
                            color: Colors.blue.shade300,
                          ),
                  ),
                ),
              ),

              // Contenido
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 🔴 Banner de evento cancelado / rechazado / pendiente
                      if (isCancelled)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.cancel_outlined,
                                color: Colors.red.shade700,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  event.motivoCancelacion != null &&
                                          event.motivoCancelacion!
                                              .trim()
                                              .isNotEmpty
                                      ? 'Este evento fue cancelado: ${event.motivoCancelacion}'
                                      : 'Este evento fue cancelado por el organizador.',
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (isRejected)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.block_outlined,
                                color: Colors.red.shade700,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  event.motivoRechazo != null &&
                                          event.motivoRechazo!.trim().isNotEmpty
                                      ? 'Este evento fue rechazado por el administrador: ${event.motivoRechazo}'
                                      : 'Este evento fue rechazado por el administrador.',
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (isPendingModeration)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.hourglass_top_outlined,
                                color: Colors.orange.shade700,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Este evento está pendiente de aprobación por un administrador. '
                                  'Los estudiantes aún no pueden verlo en el listado público.',
                                  style: TextStyle(
                                    color: Colors.orange.shade800,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (!isCancelled && !isRejected && isRegistrationClosed)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.timer_off_outlined,
                                color: Colors.red.shade700,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'El evento ya cerró las inscripciones, ya no puede registrarse.',
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Categoría
                      // Categoría + estado de cupo
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              event.categoria,
                              style: TextStyle(
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (!isCancelled && isFull)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Evento lleno',
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Título
                      Text(
                        event.titulo,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Detalles principales
                      _buildDetailItem(
                        icon: Icons.calendar_today_outlined,
                        label: 'Fecha',
                        value: dateFormat.format(event.fecha),
                      ),
                      const SizedBox(height: 12),
                      _buildDetailItem(
                        icon: Icons.access_time_outlined,
                        label: 'Hora',
                        value: horaTexto,
                      ),
                      const SizedBox(height: 12),
                      _buildDetailItem(
                        icon: Icons.location_on_outlined,
                        label: 'Ubicación',
                        value: event.ubicacion,
                      ),
                      const SizedBox(height: 24),
                      // Capacidad
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Capacidad',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                '${event.asistentes}/${event.capacidad}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: capacityPercentage.clamp(0.0, 1.0),
                              minHeight: 8,
                              backgroundColor: Colors.grey.shade300,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isCancelled
                                    ? Colors.grey
                                    : isFull
                                    ? Colors.red.shade500
                                    : Colors.green.shade500,
                              ),
                            ),
                          ),
                          if (!isCancelled && isFull) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Este evento ya no tiene lugares disponibles.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.red.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Descripción
                      const Text(
                        'Descripción',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        event.descripcion,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ==========================
                      // INFORMACIÓN DEL ORGANIZADOR (Solo Admin)
                      // ==========================
                      if (isAdmin) ...[
                        const Divider(height: 32),
                        const Text(
                          'Información del Organizador',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FutureBuilder<Map<String, dynamic>?>(
                          future: context.read<AuthProvider>().getUserById(
                            event.organizadorId,
                          ),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.blue.shade200,
                                  ),
                                ),
                                child: const Row(
                                  children: [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Text(
                                      'Cargando información del organizador...',
                                    ),
                                  ],
                                ),
                              );
                            }

                            final organizerData = snapshot.data;
                            final organizerName =
                                organizerData?['nombre'] ??
                                'Organizador desconocido';
                            final organizerEmail =
                                organizerData?['email'] ?? '';

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.blue.shade200),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.person_outlined,
                                        color: Colors.blue.shade700,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          organizerName,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (organizerEmail.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.email_outlined,
                                          color: Colors.grey.shade600,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            organizerEmail,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                      ],

                      // ======================
                      // Botones según rol
                      // ======================
                      if (!_checkingRegistration) ...[
                        if (isEventCreator)
                          // 🔹 Vista CREADOR DEL EVENTO
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Divider(height: 32),
                              const Text(
                                'Acciones de organizador',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Ver asistentes
                              SizedBox(
                                height: 48,
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    context.push(
                                      '/event-attendees/${event.id}',
                                    );
                                  },
                                  icon: const Icon(Icons.people_alt_outlined),
                                  label: const Text('Ver asistentes'),
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Editar evento
                              if (!isCancelled) ...[
                                SizedBox(
                                  height: 48,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      context.push('/edit-event/${event.id}');
                                    },
                                    icon: const Icon(Icons.edit_outlined),
                                    label: const Text('Editar evento'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],

                              // Cancelar evento (solo si aún no está cancelado)
                              if (!isCancelled)
                                SizedBox(
                                  height: 48,
                                  child: ElevatedButton.icon(
                                    onPressed: () async {
                                      final motivoController =
                                          TextEditingController();

                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Cancelar evento'),
                                          content: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                '¿Seguro que quieres cancelar este evento? '
                                                'Los estudiantes ya no podrán registrarse.',
                                              ),
                                              const SizedBox(height: 12),
                                              TextField(
                                                controller: motivoController,
                                                decoration:
                                                    const InputDecoration(
                                                      labelText:
                                                          'Motivo (opcional)',
                                                    ),
                                              ),
                                            ],
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(ctx).pop(false),
                                              child: const Text('No'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(ctx).pop(true),
                                              child: const Text('Sí, cancelar'),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (confirmed != true) return;

                                      try {
                                        await context
                                            .read<EventProvider>()
                                            .cancelEvent(
                                              event.id,
                                              motivo:
                                                  motivoController.text
                                                      .trim()
                                                      .isEmpty
                                                  ? null
                                                  : motivoController.text
                                                        .trim(),
                                            );

                                        if (!mounted) return;

                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text('Evento cancelado'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );

                                        // Opcional: regresar a "Mis eventos"
                                        context.pop();
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Error al cancelar: $e',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.cancel_outlined,
                                      color: Colors.white,
                                    ),
                                    label: const Text(
                                      'Cancelar evento',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red.shade600,
                                    ),
                                  ),
                                ),
                              if (isCancelled)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    'Este evento ya está cancelado.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.red.shade600,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),

                              // Eliminar evento (solo si ya terminó)
                              if (isEventEnded) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 48,
                                  child: ElevatedButton.icon(
                                    onPressed: () async {
                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Eliminar evento'),
                                          content: const Text(
                                            '¿Estás seguro de que quieres eliminar este evento? '
                                            'Esta acción no se puede deshacer.',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(ctx).pop(false),
                                              child: const Text('Cancelar'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(ctx).pop(true),
                                              child: const Text('Eliminar'),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (confirmed != true) return;

                                      try {
                                        await context
                                            .read<EventProvider>()
                                            .deleteEvent(event.id);

                                        if (!mounted) return;

                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text('Evento eliminado'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );

                                        context.pop(); // Regresar a la lista
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Error al eliminar: $e',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.white,
                                    ),
                                    label: const Text(
                                      'Eliminar evento',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red.shade900,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          )
                        else if (isAnyOrganizer && !isEventCreator)
                          // 🔹 Vista OTRO ORGANIZADOR (puede ver asistentes pero no editar)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Divider(height: 32),
                              const Text(
                                'Acciones disponibles',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Ver asistentes
                              SizedBox(
                                height: 48,
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    context.push(
                                      '/event-attendees/${event.id}',
                                    );
                                  },
                                  icon: const Icon(Icons.people_alt_outlined),
                                  label: const Text('Ver asistentes'),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Mensaje informativo
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.blue.shade200,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: Colors.blue.shade700,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Solo el organizador que creó este evento puede editarlo o cancelarlo.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.blue.shade700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        else if (isAdmin)
                          //  Vista ADMIN
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Divider(height: 32),

                              if (isPendingModeration) ...[
                                const Text(
                                  'Acciones de administrador',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Botón RECHAZAR
                                SizedBox(
                                  height: 48,
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      final motivoController =
                                          TextEditingController();

                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Rechazar evento'),
                                          content: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '¿Seguro que deseas rechazar "${event.titulo}"?',
                                              ),
                                              const SizedBox(height: 8),
                                              TextField(
                                                controller: motivoController,
                                                decoration:
                                                    const InputDecoration(
                                                      labelText:
                                                          'Motivo (opcional)',
                                                    ),
                                              ),
                                            ],
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(ctx).pop(false),
                                              child: const Text('Cancelar'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(ctx).pop(true),
                                              child: const Text('Rechazar'),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (confirmed != true) return;

                                      final authProvider = context
                                          .read<AuthProvider>();
                                      final admin = authProvider.currentUser;
                                      if (admin == null) return;

                                      final success = await context
                                          .read<EventProvider>()
                                          .rejectEventAsAdmin(
                                            eventId: event.id,
                                            adminId: admin.uid,
                                            motivo:
                                                motivoController.text
                                                    .trim()
                                                    .isEmpty
                                                ? null
                                                : motivoController.text.trim(),
                                          );

                                      if (!mounted) return;

                                      if (success) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text('Evento rechazado'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.close),
                                    label: const Text('Rechazar'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red.shade700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Botón APROBAR
                                SizedBox(
                                  height: 48,
                                  child: ElevatedButton.icon(
                                    onPressed: () async {
                                      final authProvider = context
                                          .read<AuthProvider>();
                                      final admin = authProvider.currentUser;
                                      if (admin == null) return;

                                      final success = await context
                                          .read<EventProvider>()
                                          .approveEventAsAdmin(
                                            eventId: event.id,
                                            adminId: admin.uid,
                                          );

                                      if (!mounted) return;

                                      if (success) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text('Evento aprobado'),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.check),
                                    label: const Text('Aprobar'),
                                  ),
                                ),
                              ] else ...[
                                // Estado cuando NO está pendiente (ya aprobado o rechazado)
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.admin_panel_settings_outlined,
                                        color: Colors.blue.shade700,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          isRejected
                                              ? 'Este evento fue rechazado. Puedes ver los detalles o modificarlo desde el panel de administración.'
                                              : 'Este evento ya fue moderado por un administrador.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.blue.shade700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Ver asistentes (Admin también puede ver)
                                SizedBox(
                                  height: 48,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      context.push(
                                        '/event-attendees/${event.id}',
                                      );
                                    },
                                    icon: const Icon(Icons.people_alt_outlined),
                                    label: const Text('Ver asistentes'),
                                  ),
                                ),
                              ],
                            ],
                          )
                        else if (!isCancelled && event.aprobado)
                          //  Vista ESTUDIANTE (solo si NO está cancelado)
                          Consumer<RegistrationProvider>(
                            builder: (context, registrationProvider, _) {
                              return Column(
                                children: [
                                  // Error banner
                                  const ErrorBanner(screenId: 'event_details'),

                                  SizedBox(
                                    width: double.infinity,
                                    height: 56,
                                    child: ElevatedButton(
                                      onPressed:
                                          _isRegistered ||
                                              isFull ||
                                              isRegistrationClosed ||
                                              registrationProvider.isLoading
                                          ? null
                                          : () async {
                                              final authProvider = context
                                                  .read<AuthProvider>();
                                              final eventProvider = context
                                                  .read<EventProvider>();

                                              if (authProvider.currentUser ==
                                                  null) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Debes iniciar sesión para registrarte',
                                                    ),
                                                  ),
                                                );
                                                return;
                                              }

                                              final currentUser =
                                                  authProvider.currentUser;
                                              if (currentUser == null) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Debes iniciar sesión para registrarte',
                                                    ),
                                                  ),
                                                );
                                                return;
                                              }

                                              final success =
                                                  await registrationProvider
                                                      .registerToEvent(
                                                        currentUser,
                                                        widget.eventId,
                                                      );

                                              if (!mounted) return;

                                              if (success) {
                                                await eventProvider
                                                    .fetchEventById(
                                                      widget.eventId,
                                                    );

                                                if (!mounted) return;

                                                setState(() {
                                                  _isRegistered = true;
                                                });

                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      '¡Te has registrado exitosamente!',
                                                    ),
                                                    backgroundColor:
                                                        Colors.green,
                                                  ),
                                                );
                                              }
                                            },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _isRegistered
                                            ? Colors.grey
                                            : isFull
                                            ? Colors.red.shade700
                                            : Colors.blue.shade700,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: registrationProvider.isLoading
                                          ? const SizedBox(
                                              height: 24,
                                              width: 24,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(Colors.white),
                                              ),
                                            )
                                          : Text(
                                              _isRegistered
                                                  ? 'Ya estás registrado'
                                                  : isRegistrationClosed
                                                  ? 'Inscripciones Cerradas'
                                                  : isFull
                                                  ? 'Evento Lleno'
                                                  : 'Registrarse',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                    ),
                                  ),
                                  if (_isRegistered) ...[
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 56,
                                      child: OutlinedButton(
                                        onPressed:
                                            registrationProvider.isLoading
                                            ? null
                                            : () async {
                                                final authProvider = context
                                                    .read<AuthProvider>();
                                                final eventProvider = context
                                                    .read<EventProvider>();

                                                final success =
                                                    await registrationProvider
                                                        .cancelRegistration(
                                                          authProvider
                                                              .currentUser!
                                                              .uid,
                                                          widget.eventId,
                                                        );

                                                if (!mounted) return;

                                                if (success) {
                                                  await eventProvider
                                                      .fetchEventById(
                                                        widget.eventId,
                                                      );

                                                  if (!mounted) return;

                                                  setState(() {
                                                    _isRegistered = false;
                                                  });

                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'Registro cancelado',
                                                      ),
                                                    ),
                                                  );
                                                }
                                              },
                                        style: OutlinedButton.styleFrom(
                                          side: BorderSide(
                                            color: Colors.red.shade700,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          'Cancelar Registro',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.red.shade700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                      ],
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.blue.shade700),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
