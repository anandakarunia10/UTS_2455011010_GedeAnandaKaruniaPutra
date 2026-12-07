import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/watering_history_model.dart';
import '../repositories/watering_history_repository.dart';

class WateringHistoryProvider extends ChangeNotifier {
  final WateringHistoryRepository _repository =
      WateringHistoryRepository();

  List<WateringHistoryModel> _histories = [];

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<WateringHistoryModel> get histories => _histories;

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;

  Future<void> fetchHistory(String plantId) async {
    _errorMessage = null;
    final cached = await _repository.getCachedWateringHistory(plantId);
    if (cached.isNotEmpty) {
      _histories = cached;
      notifyListeners();
    } else {
      _isLoading = true;
      notifyListeners();
    }

    try {
      _histories = await _repository.getWateringHistory(plantId);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addWateringHistory({
    required String plantId,
    String activityType = 'Penyiraman',
    String? notes,
    File? photoFile,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      String? photoUrl;

      if (photoFile != null && userId != null) {
        photoUrl = await _repository.uploadCarePhoto(
          photoFile,
          userId: userId,
        );
      }

      final history = WateringHistoryModel(
        plantId: plantId,
        userId: userId,
        activityType: activityType,
        wateredAt: DateTime.now(),
        notes: notes,
        photoUrl: photoUrl,
      );

      await _repository.addWateringHistory(history);

      _histories = await _repository.getWateringHistory(plantId);

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteWateringHistory({
    required String id,
    required String plantId,
  }) async {
    _errorMessage = null;

    try {
      await _repository.deleteWateringHistory(id, plantId: plantId);

      _histories = await _repository.getWateringHistory(plantId);

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearHistory() {
    _histories = [];
    _errorMessage = null;
    notifyListeners();
  }
}
