import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/my_plant_model.dart';
import '../repositories/my_plant_repository.dart';
import '../services/notification_service.dart';

class MyPlantProvider with ChangeNotifier {
  final MyPlantRepository _repository = MyPlantRepository();

  String? get _userId => Supabase.instance.client.auth.currentUser?.id;

  List<MyPlantModel> _myPlants = [];
  bool _isLoading = false;
  String _errorMessage = '';

  List<MyPlantModel> get myPlants => _myPlants;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  Future<void> fetchMyPlants() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    final userId = _userId;
    if (userId == null) {
      _myPlants = [];
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      _myPlants = await _repository.getMyPlants(userId);
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> uploadPlantImage(File imageFile) async {
    final userId = _userId;
    if (userId == null) {
      _errorMessage = 'Pengguna belum terautentikasi.';
      notifyListeners();
      return null;
    }

    try {
      return await _repository.uploadPlantImage(
        imageFile,
        userId: userId,
      );
    } catch (e) {
      _errorMessage = 'Gagal mengunggah gambar: $e';
      notifyListeners();
      return null;
    }
  }

  Future<bool> addPlant(MyPlantModel plant) async {
    try {
      await _repository.addPlant(plant);
      await fetchMyPlants();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePlant(String id, Map<String, dynamic> updates) async {
    try {
      await _repository.updatePlant(id, updates);
      await fetchMyPlants();
      if (updates.containsKey('last_watered_date') ||
          updates.containsKey('water_schedule')) {
        final plant = _myPlants.where((p) => p.id == id).firstOrNull;
        if (plant != null) {
          await NotificationService().scheduleWateringReminder(
            plantId: id,
            plantName: plant.plantName,
            waterSchedule: plant.waterSchedule,
          );
        }
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePlant(String id) async {
    try {
      await _repository.deletePlant(id);
      await NotificationService().cancelReminder(id);
      await fetchMyPlants();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}