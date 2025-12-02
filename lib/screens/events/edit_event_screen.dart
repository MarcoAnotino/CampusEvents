import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../providers/event_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/event_model.dart';

class EditEventScreen extends StatefulWidget {
  final String eventId;

  const EditEventScreen({Key? key, required this.eventId}) : super(key: key);

  @override
  State<EditEventScreen> createState() => _EditEventScreenState();
}

class _EditEventScreenState extends State<EditEventScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _capacityController = TextEditingController();
  final _timeController = TextEditingController();
  final _endTimeController = TextEditingController();
  final _imageUrlController = TextEditingController();

  DateTime? _selectedDate;
  String _selectedCategory = 'Académico'; // solo para mostrar, no se edita aún

  bool _initialized = false;

  // Para manejar imagen local + upload
  XFile? _pickedImage;
  bool _isUploadingImage = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final eventProvider = context.watch<EventProvider>();
    final event = eventProvider.selectedEvent;

    if (event == null || event.id != widget.eventId) {
      // Si no está cargado, lo traemos de Firestore
      eventProvider.fetchEventById(widget.eventId).then((_) {
        final e = eventProvider.selectedEvent;
        if (e == null) return;
        _fillFields(e);
      });
    } else {
      _fillFields(event);
    }

    _initialized = true;
  }

  void _fillFields(Event event) {
    _titleController.text = event.titulo;
    _descriptionController.text = event.descripcion;
    _locationController.text = event.ubicacion;
    _capacityController.text = event.capacidad.toString();
    _timeController.text = event.hora;
    _endTimeController.text = event.horaFin ?? '';
    _selectedDate = event.fecha;
    _selectedCategory = event.categoria;
    _imageUrlController.text = event.imagen ?? '';
    setState(() {});
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final timeParts = _timeController.text.split(':');
    final initialTime = timeParts.length == 2
        ? TimeOfDay(
            hour: int.tryParse(timeParts[0]) ?? TimeOfDay.now().hour,
            minute: int.tryParse(timeParts[1]) ?? TimeOfDay.now().minute,
          )
        : TimeOfDay.now();

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null) {
      setState(() {
        _timeController.text =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _selectEndTime(BuildContext context) async {
    final timeParts = _endTimeController.text.split(':');
    final initialTime = timeParts.length == 2
        ? TimeOfDay(
            hour: int.tryParse(timeParts[0]) ?? TimeOfDay.now().hour,
            minute: int.tryParse(timeParts[1]) ?? TimeOfDay.now().minute,
          )
        : TimeOfDay.now();

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null) {
      setState(() {
        _endTimeController.text =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final auth = context.read<AuthProvider>().currentUser;
      if (auth == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Debes iniciar sesión')));
        return;
      }

      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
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
          .child('event-images')
          .child(auth.uid)
          .child(fileName);

      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      setState(() {
        _imageUrlController.text = url; // usamos esta URL al guardar
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Imagen actualizada correctamente'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error subiendo imagen: $e'),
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

  bool hasValidImage(String? url) {
    if (url == null) return false;
    final t = url.trim();
    if (t.isEmpty) return false;
    if (t.toLowerCase() == 'null') return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final eventProvider = context.watch<EventProvider>();
    final auth = context.watch<AuthProvider>().currentUser;

    if (auth == null) {
      return const Scaffold(body: Center(child: Text('Debes iniciar sesión')));
    }

    final event = eventProvider.selectedEvent;
    if (event == null || event.id != widget.eventId) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Imagen de preview (si se eligió imagen local, se muestra esa; si no, la URL)
    ImageProvider? previewImage;
    if (_pickedImage != null) {
      previewImage = FileImage(File(_pickedImage!.path));
    } else if (hasValidImage(_imageUrlController.text)) {
      previewImage = NetworkImage(_imageUrlController.text.trim());
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Editar Evento'), centerTitle: true),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Actualizar información',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                // ===== PREVIEW IMAGEN EVENTO =====
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 220,
                        height: 140,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.blue.shade50,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: previewImage != null
                            ? Image(image: previewImage, fit: BoxFit.cover)
                            : Icon(
                                Icons.image_outlined,
                                size: 48,
                                color: Colors.blue.shade300,
                              ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _isUploadingImage
                            ? null
                            : _pickAndUploadImage,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Cambiar imagen desde galería'),
                      ),
                      if (_isUploadingImage)
                        const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Campo URL (opcional, por si pegas una URL manual)
                TextFormField(
                  controller: _imageUrlController,
                  decoration: const InputDecoration(
                    labelText: 'URL de imagen (opcional)',
                    prefixIcon: Icon(Icons.link_outlined),
                  ),
                  keyboardType: TextInputType.url,
                  onChanged: (_) {
                    setState(() {
                      _pickedImage =
                          null; // si el user escribe URL, ignoramos la local
                    });
                  },
                ),
                const SizedBox(height: 24),

                // Título
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Título del Evento',
                    prefixIcon: Icon(Icons.event_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'El título es requerido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Descripción
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'La descripción es requerida';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // (Solo mostramos categoría actual, sin editar)
                TextFormField(
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: 'Categoría',
                    prefixIcon: const Icon(Icons.category_outlined),
                    hintText: _selectedCategory,
                  ),
                ),
                const SizedBox(height: 16),

                // Ubicación
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Ubicación',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'La ubicación es requerida';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Fecha
                GestureDetector(
                  onTap: () => _selectDate(context),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fecha',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    child: Text(
                      _selectedDate != null
                          ? DateFormat(
                              'EEEE, d MMMM yyyy',
                              'es_ES',
                            ).format(_selectedDate!)
                          : 'Selecciona una fecha',
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Hora
                // Hora de inicio
                GestureDetector(
                  onTap: () => _selectTime(context),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Hora de inicio',
                      prefixIcon: Icon(Icons.access_time_outlined),
                    ),
                    child: Text(
                      _timeController.text.isNotEmpty
                          ? _timeController.text
                          : 'Selecciona una hora de inicio',
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Hora de fin
                GestureDetector(
                  onTap: () => _selectEndTime(context),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Hora de fin',
                      prefixIcon: Icon(Icons.access_time),
                    ),
                    child: Text(
                      _endTimeController.text.isNotEmpty
                          ? _endTimeController.text
                          : 'Selecciona una hora de fin',
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Capacidad
                TextFormField(
                  controller: _capacityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Capacidad Máxima',
                    prefixIcon: Icon(Icons.people_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'La capacidad es requerida';
                    }
                    if (int.tryParse(value) == null) {
                      return 'Ingresa un número válido';
                    }
                    if (int.parse(value) <= 0) {
                      return 'La capacidad debe ser mayor a 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Botón guardar
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: eventProvider.isLoading
                        ? null
                        : () async {
                            if (!_formKey.currentState!.validate()) return;

                            if (_selectedDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Selecciona una fecha válida'),
                                ),
                              );
                              return;
                            }

                            final success = await eventProvider.updateEvent(
                              eventId: event.id,
                              titulo: _titleController.text.trim(),
                              descripcion: _descriptionController.text.trim(),
                              fecha: _selectedDate!,
                              hora: _timeController.text,
                              horaFin: _endTimeController.text.isEmpty
                                  ? null
                                  : _endTimeController.text,
                              ubicacion: _locationController.text.trim(),
                              capacidad: int.parse(
                                _capacityController.text.trim(),
                              ),
                              imagen: _imageUrlController.text.trim().isEmpty
                                  ? null
                                  : _imageUrlController.text.trim(),
                            );

                            if (!mounted) return;

                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Evento actualizado'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              context.pop();
                            }
                          },
                    child: eventProvider.isLoading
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
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _capacityController.dispose();
    _timeController.dispose();
    _endTimeController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }
}
