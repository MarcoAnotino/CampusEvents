import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../models/user_model.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final AppUser? user = authProvider.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('No hay usuario autenticado'),
        ),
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
          backgroundImage:
          user.foto != null && user.foto!.trim().isNotEmpty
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
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  user.rol == 'organizador'
                      ? 'Organizador de eventos'
                      : 'Estudiante',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue.shade700,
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Información académica',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              icon: Icons.school_outlined,
              label: 'Institución',
              value: user.institucion ?? 'No especificada',
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              icon: Icons.account_balance_outlined,
              label: 'Escuela/Facultad',
              value: user.escuela ?? 'No seleccionada',
            ),
            const SizedBox(height: 16),
            const Text(
              'Intereses',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (user.intereses.isEmpty)
              Text(
                'Aún no has agregado intereses.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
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

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: Colors.blue.shade700,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context, AppUser user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Acciones',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: const Text('Editar perfil'),
          subtitle: const Text('Nombre, foto, intereses'),
          onTap: () {
            context.push('/edit-profile');
          },
        ),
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
        ListTile(
          leading: const Icon(Icons.event_available_outlined),
          title: const Text('Mis eventos registrados'),
          subtitle: const Text('Ver los eventos donde estás registrado'),
          onTap: () {
            context.push('/my-registrations');
          },
        ),
      ],
    );
  }
}
