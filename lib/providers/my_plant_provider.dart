import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/my_plant_model.dart';
import '../repositories/my_plant_repository.dart';
import '../repositories/watering_history_repository.dart';
import '../services/notification_service.dart';

class MyPlantProvider with ChangeNotifier {
  final MyPlantRepository _repository = MyPlantRepository();
  final WateringHistoryRepository _historyRepository =
      WateringHistoryRepository();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  String? get _userId => Supabase.instance.client.auth.currentUser?.id;

  List<MyPlantModel> _myPlants = [];
  bool _isLoading = false;
  bool _isOffline = false;
  int _pendingSyncCount = 0;
  String _errorMessage = '';

  List<MyPlantModel> get myPlants => _myPlants;
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  int get pendingSyncCount => _pendingSyncCount;
  String get errorMessage => _errorMessage;

  MyPlantProvider() {
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) async {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (_isOffline != !online) {
        _isOffline = !online;
        notifyListeners();
      }
      if (online) {
        await syncPending();
      }
    });
  }

  Future<void> _refreshSyncStatus() async {
    _isOffline = !(await _repository.isOnline());
    _pendingSyncCount = await _repository.getPendingCount();
  }

  Future<void> syncPending() async {
    await _repository.syncPendingOperations();
    await _historyRepository.syncPendingHistoryOperations();
    await _refreshSyncStatus();
    if (!_isOffline && _userId != null) {
      await fetchMyPlants();
    } else {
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

  Future<void> fetchMyPlants() async {
    final userId = _userId;
    if (userId == null) {
      _myPlants = [];
      _isLoading = false;
      notifyListeners();
      return;
    }

    _errorMessage = '';
    final cached = await _repository.getCachedMyPlants(userId);
    if (cached.isNotEmpty) {
      _myPlants = cached;
      notifyListeners();
    } else {
      _isLoading = true;
      notifyListeners();
    }

    try {
      await _refreshSyncStatus();
      _myPlants = await _repository.getMyPlants(userId);
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      await _refreshSyncStatus();
      _isLoading = false;
      notifyListeners();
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
    final userId = _userId;
    if (userId == null) return false;

    try {
      await _repository.updatePlant(id, updates, userId: userId);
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
    final userId = _userId;
    if (userId == null) return false;

    try {
      await _repository.deletePlant(id, userId: userId);
      await NotificationService().cancelReminder(id);
      await fetchMyPlants();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
