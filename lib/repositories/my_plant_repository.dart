import 'dart:io';
import '../models/my_plant_model.dart';
import '../services/local_cache_service.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

class MyPlantRepository {
  final SupabaseService _supabaseService = SupabaseService();
  final StorageService _storageService = StorageService();
  final LocalCacheService _cacheService = LocalCacheService();

  Future<bool> isOnline() => _cacheService.isOnline();

  Future<int> getPendingCount() async {
    final ops = await _cacheService.getPendingOperations();
    return ops.length;
  }

  Future<List<MyPlantModel>> getCachedMyPlants(String userId) async {
    return await _cacheService.getCachedMyPlants(userId);
  }

  Future<String> uploadPlantImage(
    File imageFile, {
    required String userId,
  }) async {
    return await _storageService.uploadPlantImage(
      imageFile,
      userId: userId,
    );
  }

  Future<List<MyPlantModel>> getMyPlants(String userId) async {
    if (await _cacheService.isOnline()) {
      final remotePlants = await _supabaseService.getMyPlants(userId);
      await _cacheService.cacheMyPlants(userId, remotePlants);
      return remotePlants;
    }
    return await _cacheService.getCachedMyPlants(userId);
  }

  Future<void> addPlant(MyPlantModel plant) async {
    if (await _cacheService.isOnline()) {
      await _supabaseService.addPlant(plant);
      return;
    }

    await _cacheService.addPendingOperation({
      'type': 'add_plant',
      'data': plant.toJson(),
    });

    final cached = await _cacheService.getCachedMyPlants(plant.userId);
    final tempPlant = MyPlantModel(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      userId: plant.userId,
      plantId: plant.plantId,
      plantName: plant.plantName,
      waterSchedule: plant.waterSchedule,
      lastWateredDate: plant.lastWateredDate,
      notes: plant.notes,
      healthStatus: plant.healthStatus,
      imageUrl: plant.imageUrl,
    );
    await _cacheService.cacheMyPlants(plant.userId, [tempPlant, ...cached]);
  }

  Future<void> updatePlant(
    String id,
    Map<String, dynamic> updates, {
    required String userId,
  }) async {
    if (await _cacheService.isOnline() && !id.startsWith('local_')) {
      await _supabaseService.updatePlant(id, updates);
      return;
    }

    await _cacheService.addPendingOperation({
      'type': 'update_plant',
      'id': id,
      'data': updates,
    });

    final cached = await _cacheService.getCachedMyPlants(userId);
    final updatedList = cached.map((p) {
      if (p.id != id) return p;
      return MyPlantModel(
        id: p.id,
        userId: p.userId,
        plantId: p.plantId,
        plantName: updates['plant_name']?.toString() ?? p.plantName,
        waterSchedule: updates['water_schedule']?.toString() ?? p.waterSchedule,
        lastWateredDate:
            updates['last_watered_date']?.toString() ?? p.lastWateredDate,
        notes: updates['notes']?.toString() ?? p.notes,
        healthStatus: updates['health_status']?.toString() ?? p.healthStatus,
        imageUrl: updates['image_url']?.toString() ?? p.imageUrl,
      );
    }).toList();
    await _cacheService.cacheMyPlants(userId, updatedList);
  }

  Future<void> deletePlant(
    String id, {
    required String userId,
  }) async {
    if (await _cacheService.isOnline() && !id.startsWith('local_')) {
      await _supabaseService.deletePlant(id);
      return;
    }

    if (!id.startsWith('local_')) {
      await _cacheService.addPendingOperation({
        'type': 'delete_plant',
        'id': id,
      });
    }

    final cached = await _cacheService.getCachedMyPlants(userId);
    cached.removeWhere((p) => p.id == id);
    await _cacheService.cacheMyPlants(userId, cached);
  }

  Future<void> syncPendingOperations() async {
    if (!await _cacheService.isOnline()) return;

    final pending = await _cacheService.getPendingOperations();
    if (pending.isEmpty) return;

    final remaining = <Map<String, dynamic>>[];

    for (final op in pending) {
      final type = op['type']?.toString();
      try {
        if (type == 'add_plant') {
          final plant = MyPlantModel.fromJson(
            Map<String, dynamic>.from(op['data'] as Map),
          );
          await _supabaseService.addPlant(plant);
        } else if (type == 'update_plant') {
          final id = op['id']?.toString();
          if (id != null && !id.startsWith('local_')) {
            await _supabaseService.updatePlant(
              id,
              Map<String, dynamic>.from(op['data'] as Map),
            );
          }
        } else if (type == 'delete_plant') {
          final id = op['id']?.toString();
          if (id != null && !id.startsWith('local_')) {
            await _supabaseService.deletePlant(id);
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
