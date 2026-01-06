import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../providers/auth_provider.dart';
import '../../services/error_manager.dart';
import '../../widgets/error_banner.dart';
import '../../models/user_model.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _fotoController = TextEditingController();
  final _interesesController = TextEditingController();

  bool _initialized = false;

  // NUEVO: para manejar imagen local + loading
  XFile? _pickedImage;
  bool _isUploadingImage = false;
  String? _originalPhotoUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ErrorManager>().clearError(screenId: 'edit_profile');
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final authProvider = context.read<AuthProvider>();
    final AppUser? user = authProvider.currentUser;

    if (user != null) {
      _nombreController.text = user.nombre;
      _fotoController.text = user.foto ?? '';
      _originalPhotoUrl = user.foto;
      _interesesController.text = user.intereses.join(', ');
    }

    _initialized = true;
  }

  Future<void> _pickAndUploadAvatar() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final user = authProvider.currentUser;

      if (user == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Debes iniciar sesión')));
        return;
      }

      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 85,
      );

      if (picked == null) return;

      setState(() {
        _pickedImage = picked;
        _isUploadingImage = true;
      });

      final file = File(picked.path);
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';

      final ref = FirebaseStorage.instance
          .ref()
          .child('user-profiles')
          .child(user.uid)
          .child(fileName);

      print('-------------------------------------------');
      print('Subiendo avatar a: ${ref.fullPath}');
      print('Archivo local: ${file.path}');
      print('-------------------------------------------');

      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      setState(() {
        _fotoController.text = url; // ponemos la URL en el campo
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto de perfil actualizada correctamente'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error subiendo foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final AppUser? user = authProvider.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('No hay usuario autenticado')),
      );
    }

    // Para mostrar preview (prioridad: imagen subida, luego URL, luego avatar vacío)
    ImageProvider? avatarImage;
    if (_pickedImage != null) {
      avatarImage = FileImage(File(_pickedImage!.path));
    } else if (_fotoController.text.trim().isNotEmpty) {
      avatarImage = NetworkImage(_fotoController.text.trim());
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ====== PREVIEW AVATAR + BOTÓN GALERÍA ======
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundImage: avatarImage,
                      child: avatarImage == null
                          ? Text(
                              user.nombre.isNotEmpty
                                  ? user.nombre
                                        .trim()
                                        .split(' ')
                                        .map((e) => e[0])
                                        .take(2)
                                        .join()
                                        .toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _isUploadingImage
                          ? null
                          : _pickAndUploadAvatar,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Elegir desde galería'),
                    ),
                    if (_isUploadingImage)
                      const Padding(
                        padding: EdgeInsets.only(top: 4.0),
                        child: SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                  ],
                ),
              ),
              if (_pickedImage != null || _fotoController.text.isNotEmpty)
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _pickedImage = null;
                        _fotoController.text = '';
                      });
                    },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: const Text(
                      'Eliminar foto',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              const Text(
                'Información básica',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Nombre
              TextFormField(
                controller: _nombreController,
                decoration: InputDecoration(
                  labelText: 'Nombre completo',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'El nombre es obligatorio';
                  }
                  if (value.trim().length < 3) {
                    return 'El nombre es muy corto';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Ocultamos el campo de URL manual para que solo usen la galería
              const SizedBox.shrink(),
              const SizedBox(height: 24),

              const Text(
                'Intereses',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Separa tus intereses por comas. Ejemplo: "Deportes, Música, IA, Hackatones"',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 8),

              TextFormField(
                controller: _interesesController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Interés 1, Interés 2, ...',
                  prefixIcon: const Icon(Icons.local_activity_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Error banner
              const ErrorBanner(screenId: 'edit_profile'),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: authProvider.isLoading
                      ? null
                      : () async {
                          if (!_formKey.currentState!.validate()) return;

                          context.read<ErrorManager>().clearError(
                            screenId: 'edit_profile',
                          );

                          // Procesar intereses
                          final raw = _interesesController.text.trim();
                          final intereses = raw.isEmpty
                              ? <String>[]
                              : raw
                                    .split(',')
                                    .map((e) => e.trim())
                                    .where((e) => e.isNotEmpty)
                                    .toList();

                          // Lógica para borrar foto antigua de Storage si cambió
                          final newPhotoUrl = _fotoController.text.trim();
                          if (_originalPhotoUrl != null &&
                              _originalPhotoUrl!.isNotEmpty &&
                              _originalPhotoUrl != newPhotoUrl) {
                            try {
                              print(
                                'Eliminando avatar anterior de Storage: $_originalPhotoUrl',
                              );
                              await FirebaseStorage.instance
                                  .refFromURL(_originalPhotoUrl!)
                                  .delete();
                              print('Avatar eliminado correctamente.');
                            } catch (e) {
                              print('Error eliminando avatar anterior: $e');
                            }
                          }

                          final success = await authProvider.updateUserProfile(
                            nombre: _nombreController.text.trim(),
                            foto: newPhotoUrl,
                            intereses: intereses,
                          );

                          if (!mounted) return;

                          if (success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Perfil actualizado'),
                                backgroundColor: Colors.green,
                              ),
                            );
                            context.pop(); // volver a ProfileScreen
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: authProvider.isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          'Guardar cambios',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    context.read<ErrorManager>().clearError(screenId: 'edit_profile');
    _nombreController.dispose();
    _fotoController.dispose();
    _interesesController.dispose();
    super.dispose();
  }
}
