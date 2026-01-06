import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/error_banner.dart';

/// Pantalla para que el admin vea todos los organizadores aprobados
class AdminApprovedOrganizersScreen extends StatefulWidget {
  const AdminApprovedOrganizersScreen({Key? key}) : super(key: key);

  @override
  State<AdminApprovedOrganizersScreen> createState() =>
      _AdminApprovedOrganizersScreenState();
}

class _AdminApprovedOrganizersScreenState
    extends State<AdminApprovedOrganizersScreen> {
  List<Map<String, dynamic>> _organizers = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadOrganizers();
  }

  Future<void> _loadOrganizers() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final currentUser = authProvider.currentUser;

      if (currentUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      // Obtener organizadores aprobados de la misma institución/escuela
      final organizers = await authProvider.getApprovedOrganizers(
        institucion: currentUser.institucion,
        escuela: currentUser.escuela,
      );

      setState(() {
        _organizers = organizers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar organizadores: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredOrganizers {
    if (_searchQuery.isEmpty) {
      return _organizers;
    }

    return _organizers.where((org) {
      final nombre = (org['nombre'] ?? '').toString().toLowerCase();
      final email = (org['email'] ?? '').toString().toLowerCase();
      final query = _searchQuery.toLowerCase();

      return nombre.contains(query) || email.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Organizadores Aprobados'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Error banner
          const ErrorBanner(screenId: 'admin_approved_organizers'),

          // Buscador
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o email...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),

          // Contador
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Total: ${_filteredOrganizers.length} organizador(es)',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

          const SizedBox(height: 8),

          // Lista de organizadores
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredOrganizers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty
                              ? 'No hay organizadores aprobados'
                              : 'No se encontraron resultados',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadOrganizers,
                    child: ListView.builder(
                      itemCount: _filteredOrganizers.length,
                      padding: const EdgeInsets.all(16),
                      itemBuilder: (context, index) {
                        final organizer = _filteredOrganizers[index];
                        return _buildOrganizerCard(organizer);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrganizerCard(Map<String, dynamic> organizer) {
    final nombre = organizer['nombre'] ?? 'Sin nombre';
    final email = organizer['email'] ?? '';
    final institucion = organizer['institucion'] ?? '';
    final escuela = organizer['escuela'] ?? '';
    final createdAt = organizer['createdAt'];

    String fechaRegistro = 'Fecha desconocida';
    if (createdAt != null) {
      try {
        final timestamp = createdAt as dynamic;
        final date = timestamp.toDate();
        fechaRegistro = '${date.day}/${date.month}/${date.year}';
      } catch (e) {
        // Ignore
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nombre
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.blue.shade100,
                  child: Icon(Icons.person, color: Colors.blue.shade700),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 16,
                            color: Colors.green.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Aprobado',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.green.shade600,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            // Email
            if (email.isNotEmpty)
              _buildInfoRow(Icons.email_outlined, 'Email', email),

            // Institución
            if (institucion.isNotEmpty)
              _buildInfoRow(Icons.school_outlined, 'Institución', institucion),

            // Escuela
            if (escuela.isNotEmpty)
              _buildInfoRow(Icons.business_outlined, 'Escuela', escuela),

            // Fecha de registro
            _buildInfoRow(
              Icons.calendar_today_outlined,
              'Registrado',
              fechaRegistro,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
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
      ),
    );
  }
}
