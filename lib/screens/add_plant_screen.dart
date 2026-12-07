
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';

import '../providers/my_plant_provider.dart';
import '../models/my_plant_model.dart';
import '../models/plant_api_model.dart';

class AddPlantScreen extends StatefulWidget {
  final MyPlantModel? plant;
  final PlantApiModel? catalogPlant;

  const AddPlantScreen({
    super.key,
    this.plant,
    this.catalogPlant,
  });

  @override
  State<AddPlantScreen> createState() => _AddPlantScreenState();
}

class _AddPlantScreenState extends State<AddPlantScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _scheduleController;
  late TextEditingController _lastWateredController;
  late TextEditingController _imageController;
  late TextEditingController _notesController;

  late String _healthStatus;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.plant?.plantName ??
          widget.catalogPlant?.commonName ??
          '',
    );

    _scheduleController = TextEditingController(
      text: widget.plant?.waterSchedule ??
          widget.catalogPlant?.watering ??
          '',
    );

    _lastWateredController = TextEditingController(
      text: widget.plant?.lastWateredDate ?? '',
    );

    _imageController = TextEditingController(
      text: widget.plant?.imageUrl ??
          widget.catalogPlant?.imageUrl ??
          '',
    );

    _healthStatus = _normalizeHealthStatus(
      widget.plant?.healthStatus ?? 'Healthy',
    );

    _notesController = TextEditingController(
      text: widget.plant?.notes ?? '',
    );
  }

  String _normalizeHealthStatus(String status) {
    final normalized = status.trim().toLowerCase();

    if (normalized == 'needs care' ||
        normalized == 'perlu perhatian') {
      return 'Needs Care';
    }

    return 'Healthy';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _scheduleController.dispose();
    _lastWateredController.dispose();
    _imageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() {
        _selectedImage = File(picked.path);
      });
    }
  }

  Future<void> _savePlant() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedImage == null && _imageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih foto tanaman terlebih dahulu'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final provider = Provider.of<MyPlantProvider>(
      context,
      listen: false,
    );

    try {
      String finalImageUrl = _imageController.text.trim();
      if (_selectedImage != null) {
        final uploadedUrl = await provider.uploadPlantImage(_selectedImage!);
        if (uploadedUrl == null) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                provider.errorMessage.isNotEmpty
                    ? provider.errorMessage
                    : 'Gagal mengunggah foto tanaman',
              ),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        finalImageUrl = uploadedUrl;
      }

      final newPlant = MyPlantModel(
        id: widget.plant?.id,
        userId: widget.plant?.userId ??
            Supabase.instance.client.auth.currentUser?.id ??
            '',
        plantId: widget.plant?.plantId ??
            widget.catalogPlant?.id ??
            0,
        plantName: _nameController.text.trim(),
        waterSchedule: _scheduleController.text.trim(),
        lastWateredDate: _lastWateredController.text.trim(),
        imageUrl: finalImageUrl,
        healthStatus: _healthStatus,
        notes: _notesController.text.trim(),
      );

      final bool success;
      if (widget.plant == null || widget.plant!.id == null) {
        success = await provider.addPlant(newPlant);
      } else {
        success = await provider.updatePlant(
          widget.plant!.id!,
          newPlant.toJson(),
        );
      }

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (success) {
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              provider.errorMessage.isNotEmpty
                  ? 'Gagal menyimpan tanaman: ${provider.errorMessage}'
                  : 'Gagal menyimpan tanaman',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan gambar/data tanaman: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing =
        widget.plant != null && widget.plant!.id != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF2D3748),
        title: Text(
          isEditing ? 'Edit Tanaman' : 'Tambah Tanaman',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: _inputDecoration(
                        'Nama Tanaman',
                        Icons.eco_outlined,
                      ),
                      validator: (value) =>
                          value == null || value.isEmpty
                              ? 'Nama tanaman tidak boleh kosong'
                              : null,
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _scheduleController,
                      decoration: _inputDecoration(
                        'Jadwal Penyiraman',
                        Icons.schedule,
                      ),
                      validator: (value) =>
                          value == null || value.isEmpty
                              ? 'Jadwal tidak boleh kosong'
                              : null,
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _lastWateredController,
                      decoration: _inputDecoration(
                        'Terakhir Disiram',
                        Icons.water_drop_outlined,
                      ),
                      validator: (value) =>
                          value == null || value.isEmpty
                              ? 'Tanggal siram terakhir tidak boleh kosong'
                              : null,
                    ),

                    const SizedBox(height: 16),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 180,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _selectedImage != null
                              ? Image.file(
                                  _selectedImage!,
                                  fit: BoxFit.cover,
                                )
                              : (_imageController.text.trim().isNotEmpty
                                  ? Image.network(
                                      _imageController.text.trim(),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          size: 42,
                                          color: Color(0xFF94A3B8),
                                        ),
                                      ),
                                    )
                                  : const Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.add_photo_alternate_outlined,
                                          size: 42,
                                          color: Color(0xFF94A3B8),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Belum ada foto dipilih',
                                          style: TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    )),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isLoading
                                    ? null
                                    : () => _pickImage(ImageSource.camera),
                                icon: const Icon(Icons.camera_alt_outlined),
                                label: const Text('Kamera'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF4CAF50),
                                  side: const BorderSide(
                                    color: Color(0xFF4CAF50),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isLoading
                                    ? null
                                    : () => _pickImage(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Galeri'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF4CAF50),
                                  side: const BorderSide(
                                    color: Color(0xFF4CAF50),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Dropdown Status Kesehatan
                    DropdownButtonFormField<String>(
                      initialValue: _healthStatus,
                      isExpanded: true,
                      decoration: _inputDecoration(
                        'Status Kesehatan',
                        Icons.health_and_safety_outlined,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Healthy',
                          child: Text('Sehat'),
                        ),
                        DropdownMenuItem(
                          value: 'Needs Care',
                          child: Text('Perlu Perhatian'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _healthStatus = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _notesController,
                      decoration: _inputDecoration(
                        'Catatan',
                        Icons.note_outlined,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _savePlant,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          isEditing
                              ? 'Simpan Perubahan'
                              : 'Tambah Tanaman',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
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

  InputDecoration _inputDecoration(
    String label,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: Color(0xFF718096),
        fontSize: 14,
      ),
      prefixIcon: Icon(
        icon,
        color: const Color(0xFF4CAF50),
      ),
      filled: true,
      fillColor: const Color(0xFFF7FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFF4CAF50),
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Colors.redAccent,
          width: 1,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
    );
  }
}
