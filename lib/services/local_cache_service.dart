import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/my_plant_model.dart';
import '../models/watering_history_model.dart';

class LocalCacheService {
  static const String _plantsKeyPrefix = 'cached_my_plants_';
  static const String _historyKeyPrefix = 'cached_watering_history_';
  static const String _pendingQueueKey = 'pending_sync_queue';

  Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<void> cacheMyPlants(String userId, List<MyPlantModel> plants) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      plants
          .map((p) => {
                ...p.toJson(),
                if (p.id != null) 'id': p.id,
              })
          .toList(),
    );
    await prefs.setString('$_plantsKeyPrefix$userId', encoded);
  }

  Future<List<MyPlantModel>> getCachedMyPlants(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_plantsKeyPrefix$userId');
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => MyPlantModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> cacheWateringHistory(
    String plantId,
    List<WateringHistoryModel> histories,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      histories
          .map((h) => {
                ...h.toJson(),
                if (h.id != null) 'id': h.id,
              })
          .toList(),
    );
    await prefs.setString('$_historyKeyPrefix$plantId', encoded);
  }

  Future<List<WateringHistoryModel>> getCachedWateringHistory(
    String plantId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_historyKeyPrefix$plantId');
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => WateringHistoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getPendingOperations() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingQueueKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> addPendingOperation(Map<String, dynamic> operation) async {
    final current = await getPendingOperations();
    current.add(operation);
    await savePendingOperations(current);
  }

  Future<void> savePendingOperations(
    List<Map<String, dynamic>> operations,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingQueueKey, jsonEncode(operations));
  }
}
