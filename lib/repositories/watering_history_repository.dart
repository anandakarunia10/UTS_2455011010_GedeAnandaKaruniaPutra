import 'dart:io';
import '../models/watering_history_model.dart';
import '../services/local_cache_service.dart';
import '../services/storage_service.dart';
import '../services/watering_history_service.dart';

class WateringHistoryRepository {
  final WateringHistoryService _service = WateringHistoryService();
  final StorageService _storageService = StorageService();
  final LocalCacheService _cacheService = LocalCacheService();

  Future<List<WateringHistoryModel>> getCachedWateringHistory(
    String plantId,
  ) async {
    return await _cacheService.getCachedWateringHistory(plantId);
  }

  Future<List<WateringHistoryModel>> getWateringHistory(
    String plantId,
  ) async {
    if (await _cacheService.isOnline()) {
      final remote = await _service.getWateringHistory(plantId);
      await _cacheService.cacheWateringHistory(plantId, remote);
      return remote;
    }
    return await _cacheService.getCachedWateringHistory(plantId);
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
    if (await _cacheService.isOnline()) {
      await _service.addWateringHistory(history);
      return;
    }

    await _cacheService.addPendingOperation({
      'type': 'add_history',
      'data': history.toJson(),
    });

    final cached = await _cacheService.getCachedWateringHistory(history.plantId);
    final tempHistory = WateringHistoryModel(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      plantId: history.plantId,
      userId: history.userId,
      activityType: history.activityType,
      wateredAt: history.wateredAt,
      notes: history.notes,
      photoUrl: history.photoUrl,
    );
    await _cacheService.cacheWateringHistory(
      history.plantId,
      [tempHistory, ...cached],
    );
  }

  Future<void> deleteWateringHistory(
    String id, {
    required String plantId,
  }) async {
    if (await _cacheService.isOnline() && !id.startsWith('local_')) {
      await _service.deleteWateringHistory(id);
      return;
    }

    if (!id.startsWith('local_')) {
      await _cacheService.addPendingOperation({
        'type': 'delete_history',
        'id': id,
      });
    }

    final cached = await _cacheService.getCachedWateringHistory(plantId);
    cached.removeWhere((h) => h.id == id);
    await _cacheService.cacheWateringHistory(plantId, cached);
  }

  Future<void> syncPendingHistoryOperations() async {
    if (!await _cacheService.isOnline()) return;

    final pending = await _cacheService.getPendingOperations();
    if (pending.isEmpty) return;

    final remaining = <Map<String, dynamic>>[];

    for (final op in pending) {
      final type = op['type']?.toString();
      try {
        if (type == 'add_history') {
          final history = WateringHistoryModel.fromJson(
            Map<String, dynamic>.from(op['data'] as Map),
          );
          await _service.addWateringHistory(history);
        } else if (type == 'delete_history') {
          final id = op['id']?.toString();
          if (id != null && !id.startsWith('local_')) {
            await _service.deleteWateringHistory(id);
          }
        } else {
          remaining.add(op);
        }
      } catch (_) {
        remaining.add(op);
      }
    }

    await _cacheService.savePendingOperations(remaining);
  }
}
