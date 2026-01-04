// lib/screens/settings/notification_preferences_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:campus_events/models/notification_preferences_model.dart';
import 'package:campus_events/models/user_model.dart';

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({Key? key}) : super(key: key);

  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  NotificationPreferences _preferences = const NotificationPreferences();
  bool _isLoading = true;
  bool _isSaving = false;
  String? _userRole;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data()!;
        _userRole = userData['rol'] as String?;

        setState(() {
          _preferences =
              NotificationPreferences.fromMap(userData['notificationPrefs']);
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error cargando preferencias: $e');
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al cargar preferencias'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _savePreferences() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .update({
        'notificationPrefs': _preferences.toMap(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Preferencias guardadas correctamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error guardando preferencias: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al guardar preferencias'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  void _updatePreference(NotificationPreferences newPrefs) {
    setState(() {
      _preferences = newPrefs;
    });
    _savePreferences();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Encabezado
                    const Text(
                      'Configura cómo y cuándo quieres recibir notificaciones',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Confirmaciones de registro
                    _buildSectionTitle('Registros a eventos'),
                    Card(
                      child: SwitchListTile(
                        title: const Text('Confirmación de registro'),
                        subtitle: const Text(
                            'Recibe una notificación cuando te registres a un evento'),
                        value: _preferences.confirmaciones,
                        onChanged: (value) {
                          _updatePreference(
                            _preferences.copyWith(confirmaciones: value),
                          );
                        },
                        activeColor: Theme.of(context).primaryColor,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Recordatorios
                    _buildSectionTitle('Recordatorios'),
                    Card(
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: const Text('Recordatorios de eventos'),
                            subtitle: const Text(
                                'Recibe recordatorios antes de tus eventos'),
                            value: _preferences.recordatorios,
                            onChanged: (value) {
                              _updatePreference(
                                _preferences.copyWith(recordatorios: value),
                              );
                            },
                            activeColor: Theme.of(context).primaryColor,
                          ),
                          if (_preferences.recordatorios)
                            ListTile(
                              leading: const Icon(Icons.schedule),
                              title: const Text('Tiempo de recordatorio'),
                              subtitle:
                                  Text(_preferences.recordatorioTiempoLabel),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _showReminderTimeDialog(),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Cambios en eventos
                    _buildSectionTitle('Actualizaciones de eventos'),
                    Card(
                      child: SwitchListTile(
                        title: const Text('Cambios en eventos'),
                        subtitle: const Text(
                            'Recibe notificaciones cuando un evento se actualice o cancele'),
                        value: _preferences.cambiosEvento,
                        onChanged: (value) {
                          _updatePreference(
                            _preferences.copyWith(cambiosEvento: value),
                          );
                        },
                        activeColor: Theme.of(context).primaryColor,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Solo para organizadores
                    if (_userRole == 'organizador' || _userRole == 'admin') ...[
                      _buildSectionTitle('Organizador'),
                      Card(
                        child: SwitchListTile(
                          title: const Text('Nuevos registros'),
                          subtitle: const Text(
                              'Recibe notificaciones cuando alguien se registre a tus eventos'),
                          value: _preferences.nuevoRegistro,
                          onChanged: (value) {
                            _updatePreference(
                              _preferences.copyWith(nuevoRegistro: value),
                            );
                          },
                          activeColor: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],

                    const SizedBox(height: 80),
                  ],
                ),

                // Indicador de guardado
                if (_isSaving)
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Guardando...',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Future<void> _showReminderTimeDialog() async {
    final times = [
      {'value': 24.0, 'label': '24 horas antes'},
      {'value': 12.0, 'label': '12 horas antes'},
      {'value': 1.0, 'label': '1 hora antes'},
      {'value': 0.5, 'label': '30 minutos antes'},
    ];

    final selected = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tiempo de recordatorio'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: times.map((time) {
            final isSelected =
                time['value'] == _preferences.recordatorioTiempo;
            return RadioListTile<double>(
              title: Text(time['label'] as String),
              value: time['value'] as double,
              groupValue: _preferences.recordatorioTiempo,
              onChanged: (value) {
                Navigator.of(context).pop(value);
              },
              activeColor: Theme.of(context).primaryColor,
              selected: isSelected,
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );

    if (selected != null) {
      _updatePreference(
        _preferences.copyWith(recordatorioTiempo: selected),
      );
    }
  }
}
