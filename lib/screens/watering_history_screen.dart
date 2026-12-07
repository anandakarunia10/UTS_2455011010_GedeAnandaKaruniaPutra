import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/my_plant_model.dart';
import '../providers/my_plant_provider.dart';
import '../providers/watering_history_provider.dart';
import '../services/notification_service.dart';

class WateringHistoryScreen extends StatefulWidget {
  final MyPlantModel plant;

  const WateringHistoryScreen({
    super.key,
    required this.plant,
  });

  @override
  State<WateringHistoryScreen> createState() =>
      _WateringHistoryScreenState();
}

class _WateringHistoryScreenState extends State<WateringHistoryScreen> {
  static const Color _primaryGreen = Color(0xFF83A936);
  static const Color _background = Color(0xFFF4F6F1);

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (!mounted || widget.plant.id == null) return;

      context.read<WateringHistoryProvider>().fetchHistory(
            widget.plant.id!,
          );
    });
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final year = localDate.year.toString();
    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return '$day/$month/$year • $hour:$minute';
  }

  String _formatLastWateredDate(DateTime date) {
    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final year = localDate.year.toString();

    return '$day/$month/$year';
  }

  IconData _activityIcon(String type) {
    switch (type) {
      case 'Pemupukan':
        return Icons.science_outlined;
      case 'Pemangkasan':
        return Icons.content_cut_rounded;
      case 'Ganti Pot':
        return Icons.yard_outlined;
      case 'Penyiraman':
      default:
        return Icons.water_drop_rounded;
    }
  }

  Color _activityColor(String type) {
    switch (type) {
      case 'Pemupukan':
        return Colors.orange.shade700;
      case 'Pemangkasan':
        return Colors.purple.shade600;
      case 'Ganti Pot':
        return Colors.brown.shade600;
      case 'Penyiraman':
      default:
        return Colors.blue.shade600;
    }
  }

  Future<void> _addCareLog({String initialActivity = 'Penyiraman'}) async {
    final result = await showDialog<_CareLogInput>(
      context: context,
      builder: (dialogContext) {
        return _CareLogDialog(initialActivity: initialActivity);
      },
    );

    if (result == null || !mounted) return;
    if (widget.plant.id == null) return;

    final historyProvider = context.read<WateringHistoryProvider>();
    final plantProvider = context.read<MyPlantProvider>();

    final success = await historyProvider.addWateringHistory(
      plantId: widget.plant.id!,
      activityType: result.activityType,
      notes: result.notes,
      photoFile: result.photoFile,
    );

    if (!mounted) return;

    if (success) {
      if (result.activityType == 'Penyiraman') {
        final now = DateTime.now();
        await plantProvider.updatePlant(
          widget.plant.id!,
          {'last_watered_date': _formatLastWateredDate(now)},
        );
        await NotificationService().scheduleWateringReminder(
          plantId: widget.plant.id!,
          plantName: widget.plant.plantName,
          waterSchedule: widget.plant.waterSchedule,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${result.activityType} berhasil dicatat ke jurnal'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan: ${historyProvider.errorMessage ?? 'Terjadi kesalahan'}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        title: const Text('Jurnal Perawatan'),
      ),
      body: Consumer<WateringHistoryProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: _primaryGreen),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: provider.isSaving
                            ? null
                            : () => _addCareLog(initialActivity: 'Penyiraman'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.water_drop_rounded),
                        label: const Text(
                          'Sudah Disiram',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: provider.isSaving
                          ? null
                          : () => _addCareLog(initialActivity: 'Pemupukan'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primaryGreen,
                        side: const BorderSide(color: _primaryGreen),
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Aktivitas'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: provider.histories.isEmpty
                    ? Center(
                        child: Text(
                          'Belum ada catatan perawatan untuk ${widget.plant.plantName}.',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: provider.histories.length,
                        itemBuilder: (context, index) {
                          final item = provider.histories[index];
                          final color = _activityColor(item.activityType);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor:
                                          color.withValues(alpha: 0.12),
                                      child: Icon(
                                        _activityIcon(item.activityType),
                                        color: color,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.activityType,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Text(
                                            _formatDate(item.wateredAt),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (item.id != null &&
                                        widget.plant.id != null)
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.redAccent,
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          provider.deleteWateringHistory(
                                            id: item.id!,
                                            plantId: widget.plant.id!,
                                          );
                                        },
                                      ),
                                  ],
                                ),
                                if (item.notes != null &&
                                    item.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    item.notes!,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                                if (item.photoUrl != null &&
                                    item.photoUrl!.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      item.photoUrl!,
                                      height: 150,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CareLogInput {
  final String activityType;
  final String? notes;
  final File? photoFile;

  const _CareLogInput({
    required this.activityType,
    this.notes,
    this.photoFile,
  });
}

class _CareLogDialog extends StatefulWidget {
  final String initialActivity;

  const _CareLogDialog({required this.initialActivity});

  @override
  State<_CareLogDialog> createState() => _CareLogDialogState();
}

class _CareLogDialogState extends State<_CareLogDialog> {
  static const List<String> _activities = [
    'Penyiraman',
    'Pemupukan',
    'Pemangkasan',
    'Ganti Pot',
  ];

  late String _selectedActivity;
  final _notesController = TextEditingController();
  final _picker = ImagePicker();
  File? _photoFile;

  @override
  void initState() {
    super.initState();
    _selectedActivity = _activities.contains(widget.initialActivity)
        ? widget.initialActivity
        : 'Penyiraman';
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked != null) {
      setState(() {
        _photoFile = File(picked.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Catat Aktivitas Perawatan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedActivity,
              decoration: const InputDecoration(
                labelText: 'Jenis Aktivitas',
                border: OutlineInputBorder(),
              ),
              items: _activities
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(type),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedActivity = value;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (_photoFile != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  _photoFile!,
                  height: 120,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Kamera'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Galeri'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            final notes = _notesController.text.trim();
            Navigator.pop(
              context,
              _CareLogInput(
                activityType: _selectedActivity,
                notes: notes.isEmpty ? null : notes,
                photoFile: _photoFile,
              ),
            );
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
