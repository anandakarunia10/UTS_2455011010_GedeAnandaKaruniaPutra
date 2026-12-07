import 'dart:io';
import '../models/watering_history_model.dart';
import '../services/storage_service.dart';
import '../services/watering_history_service.dart';

class WateringHistoryRepository {
  final WateringHistoryService _service = WateringHistoryService();
  final StorageService _storageService = StorageService();

  Future<List<WateringHistoryModel>> getWateringHistory(
    String plantId,
  ) async {
    return await _service.getWateringHistory(plantId);
  }

  Future<String> uploadCarePhoto(
    File imageFile, {
    required String userId,
  }) async {
    return await _storageService.uploadPlantImage(
      imageFile,
      userId: userId,
    );
  }

  Future<void> addWateringHistory(
    WateringHistoryModel history,
  ) async {
    await _service.addWateringHistory(history);
  }

  Future<void> deleteWateringHistory(String id) async {
    await _service.deleteWateringHistory(id);
  }
}
