import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../models/user_model.dart';

/// Pantalla del administrador para aprobar/rechazar organizadores pendientes
class AdminPendingOrganizersScreen extends StatefulWidget {
  const AdminPendingOrganizersScreen({Key? key}) : super(key: key);

  @override
  State<AdminPendingOrganizersScreen> createState() =>
      _AdminPendingOrganizersScreenState();
}

class _AdminPendingOrganizersScreenState
    extends State<AdminPendingOrganizersScreen> {
  List<AppUser> _pendingOrganizers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPendingOrganizers();
  }

  Future<void> _loadPendingOrganizers() async {
    setState(() => _isLoading = true);

    final auth = context.read<AuthProvider>().currentUser;
    if (auth != null) {
      final organizers = await context.read<AuthProvider>().fetchPendingOrganizers(
            institucion: auth.institucion,
            escuela: auth.escuela,
          );

      if (mounted) {
        setState(() {
          _pendingOrganizers = organizers;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>().currentUser;

    if (auth == null || auth.rol != 'admin') {
      return const Scaffold(
        body: Center(
          child: Text('No tienes permisos para ver esta pantalla'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Solicitudes de Organizadores'),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _loadPendingOrganizers,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _pendingOrganizers.isEmpty
                ? _buildEmptyState()
                : _buildOrganizersList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 60),
            Icon(
              Icons.inbox_outlined,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No hay solicitudes pendientes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Cuando haya organizadores esperando aprobación aparecerán aquí',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOrganizersList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingOrganizers.length,
      itemBuilder: (context, index) {
        final organizer = _pendingOrganizers[index];
        return _buildOrganizerCard(organizer);
      },
    );
  }

  Widget _buildOrganizerCard(AppUser organizer) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nombre y email
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.blue.shade100,
                  child: Icon(
                    Icons.person,
                    color: Colors.blue.shade700,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        organizer.nombre,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        organizer.email,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Información
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  _buildInfoRow(
                    Icons.account_balance,
                    'Institución',
                    organizer.institucion ?? 'N/A',
                  ),
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    Icons.school,
                    'Escuela',
                    organizer.escuela ?? 'N/A',
                  ),
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    Icons.calendar_today,
                    'Fecha de registro',
                    _formatDate(organizer.createdAt),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Botones de acción
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showRejectDialog(organizer),
                    icon: const Icon(Icons.close),
                    label: const Text('Rechazar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _approveOrganizer(organizer),
                    icon: const Icon(Icons.check),
                    label: const Text('Aprobar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _approveOrganizer(AppUser organizer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aprobar Organizador'),
        content: Text(
          '¿Confirmas que deseas aprobar a ${organizer.nombre} como organizador de eventos?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
            ),
            child: const Text('Aprobar', style: TextStyle(color: Colors.white),),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final success =
        await context.read<AuthProvider>().approveOrganizer(organizer.uid);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${organizer.nombre} ha sido aprobado'),
          backgroundColor: Colors.green.shade600,
        ),
      );
      _loadPendingOrganizers();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al aprobar el organizador'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showRejectDialog(AppUser organizer) async {
    final motivoController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar Organizador'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Seguro que deseas rechazar a ${organizer.nombre}?'),
            const SizedBox(height: 16),
            TextField(
              controller: motivoController,
              decoration: const InputDecoration(
                labelText: 'Motivo (opcional)',
                hintText: 'Describe por qué rechazas esta solicitud',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Rechazar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final success = await context.read<AuthProvider>().rejectOrganizer(
          organizer.uid,
          motivo: motivoController.text.trim().isEmpty
              ? null
              : motivoController.text.trim(),
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${organizer.nombre} ha sido rechazado'),
          backgroundColor: Colors.orange.shade700,
        ),
      );
      _loadPendingOrganizers();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al rechazar el organizador'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
