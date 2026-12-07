import 'dart:io';
import '../models/my_plant_model.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

class MyPlantRepository {
  final SupabaseService _supabaseService = SupabaseService();
  final StorageService _storageService = StorageService();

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
    return await _supabaseService.getMyPlants(userId);
  }

  Future<void> addPlant(MyPlantModel plant) async {
    await _supabaseService.addPlant(plant);
  }

  Future<void> updatePlant(String id, Map<String, dynamic> updates) async {
    await _supabaseService.updatePlant(id, updates);
  }

  Future<void> deletePlant(String id) async {
    await _supabaseService.deletePlant(id);
  }
}