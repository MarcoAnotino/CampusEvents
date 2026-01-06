import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../models/user_model.dart';
import '../../data/institutions.dart';

String roleLabel(AppUser user) {
  switch (user.rol) {
    case 'admin':
      return 'Administrador';
    case 'organizador':
      return 'Organizador de eventos';
    default:
      return 'Estudiante';
  }
}

Color roleBorderColor(AppUser user) {
  switch (user.rol) {
    case 'admin':
      return Color(0xFF000080);
    case 'organizador':
      return Color(0xFFFFA500);
    case 'estudiante':
      return Colors.blue.shade50;
    default:
      return Colors.grey.shade700;
  }
}

Color roleTextColor(AppUser user) {
  switch (user.rol) {
    case 'admin':
      return Colors.white;
    case 'organizador':
      return Colors.black;
    case 'estudiante':
      return Colors.blue.shade700;
    default:
      return Colors.grey.shade700;
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final AppUser? user = authProvider.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('No hay usuario autenticado')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Editar perfil',
            onPressed: () {
              context.push('/edit-profile');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(user),
            const SizedBox(height: 24),
            _buildInfoSection(user),
            const SizedBox(height: 24),
            _buildActions(context, user),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppUser user) {
    final initials = user.nombre.isNotEmpty
        ? user.nombre.trim().split(' ').map((e) => e[0]).take(2).join()
        : 'U';

    return Row(
      children: [
        CircleAvatar(
          radius: 32,
          backgroundImage: user.foto != null && user.foto!.trim().isNotEmpty
              ? NetworkImage(user.foto!.trim())
              : null,
          child: (user.foto == null || user.foto!.trim().isEmpty)
              ? Text(
                  initials.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.nombre,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                user.email,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: roleBorderColor(user),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  roleLabel(user),
                  style: TextStyle(
                    fontSize: 12,
                    color: roleTextColor(user),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoSection(AppUser user) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Información académica',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              icon: Icons.school_outlined,
              label: 'Institución',
              value: user.institucion ?? 'No especificada',
              logoPath: _getInstitutionLogo(user.institucion),
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              icon: Icons.account_balance_outlined,
              label: 'Escuela/Facultad',
              value: user.escuela ?? 'No seleccionada',
              logoPath: _getSchoolLogo(user.institucion, user.escuela),
            ),
            const SizedBox(height: 16),
            const Text(
              'Intereses',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (user.intereses.isEmpty)
              Text(
                'Aún no has agregado intereses.',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: user.intereses
                    .map(
                      (i) => Chip(
                        label: Text(i),
                        backgroundColor: Colors.blue.shade50,
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  String? _getInstitutionLogo(String? institution) {
    if (institution == null) return null;
    switch (institution.toUpperCase()) {
      case 'IPN':
        return 'assets/logos/ipn/ipn_logo.png';
      case 'UNAM':
        return 'assets/logos/unam/unam_logo.png';
      case 'UAM':
        return 'assets/logos/uam/uam.png';
      default:
        return null;
    }
  }

  String? _getSchoolLogo(String? institution, String? school) {
    if (institution == null || school == null) return null;

    final schools = schoolsByInstitution[institution];
    if (schools == null) return null;

    try {
      final schoolInfo = schools.firstWhere((s) => s.name == school);
      return schoolInfo.logoAsset;
    } catch (_) {
      return null;
    }
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    String? logoPath,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.blue.shade700),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (logoPath != null) ...[
                    const SizedBox(width: 8),
                    Image.asset(
                      logoPath,
                      height: 20,
                      width: 20,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context, AppUser user) {
    final bool isOrganizer = user.rol == 'organizador';
    final bool isAdmin = user.rol == 'admin';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Acciones',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),

        // Editar perfil (para todos)
        ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: const Text('Editar perfil'),
          subtitle: const Text('Nombre, foto, intereses'),
          onTap: () {
            context.push('/edit-profile');
          },
        ),

        // Mis eventos creados (SOLO para organizadores)
        if (isOrganizer)
          ListTile(
            leading: const Icon(Icons.event_note_outlined),
            title: const Text('Mis eventos'),
            subtitle: const Text('Ver eventos que he creado'),
            onTap: () {
              context.push('/my-events');
            },
          ),

        // Cambiar escuela (para estudiantes)
        if (!isOrganizer && !isAdmin)
          ListTile(
            leading: const Icon(Icons.location_city_outlined),
            title: const Text('Cambiar escuela'),
            subtitle: Text(
              user.escuela == null
                  ? 'Seleccionar escuela/facultad'
                  : 'Actual: ${user.escuela}',
            ),
            onTap: () {
              context.push('/select-school');
            },
          ),

        // Panel de eventos pendientes SOLO admin
        if (isAdmin)
          ListTile(
            leading: const Icon(Icons.fact_check_outlined),
            title: const Text('Eventos pendientes por aprobar'),
            subtitle: const Text(
              'Revisa y aprueba eventos de tu institución/escuela',
            ),
            onTap: () {
              context.push('/admin-pending-events');
            },
          ),

        // Panel de organizadores pendientes SOLO admin
        if (isAdmin)
          ListTile(
            leading: const Icon(Icons.people_outline),
            title: const Text('Organizadores pendientes'),
            subtitle: const Text(
              'Aprueba solicitudes de organizadores de eventos',
            ),
            onTap: () {
              context.push('/admin-pending-organizers');
            },
          ),
        if (isAdmin)
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Ver organizadores'),
            subtitle: const Text('Consulta la lista de organizadores activos'),
            onTap: () {
              context.push('/admin-approved-organizers');
            },
          ),

        if (isAdmin)
          ListTile(
            leading: const Icon(Icons.event),
            title: const Text('Ver todos los eventos'),
            subtitle: const Text(
              'Visualiza todos los eventos de tu institución/escuela',
            ),
            onTap: () {
              context.push('/admin-all-events');
            },
          ),

        // Mis eventos registrados SOLO para estudiantes
        if (!isOrganizer && !isAdmin)
          ListTile(
            leading: const Icon(Icons.event_available_outlined),
            title: const Text('Mis eventos registrados'),
            subtitle: const Text('Ver los eventos donde estás registrado'),
            onTap: () {
              context.push('/my-registrations');
            },
          ),

        // Notificaciones (para todos)
        ListTile(
          leading: const Icon(Icons.notifications_outlined),
          title: const Text('Notificaciones'),
          subtitle: const Text('Configurar preferencias de notificaciones'),
          onTap: () {
            context.push('/notification-preferences');
          },
        ),

        const Divider(height: 24),

        // Cerrar sesión (para todos)
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Cerrar sesión'),
          subtitle: const Text('Salir de CampusEvents en este dispositivo'),
          onTap: () {
            context.read<AuthProvider>().logout();
            context.go('/login'); // Redirigir a pantalla de login
          },
        ),
      ],
    );
  }
}
