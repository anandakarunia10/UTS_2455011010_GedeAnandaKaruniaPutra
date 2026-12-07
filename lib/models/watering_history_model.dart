class WateringHistoryModel {
  final String? id;
  final String plantId;
  final String? userId;
  final String activityType;
  final DateTime wateredAt;
  final String? notes;
  final String? photoUrl;

  const WateringHistoryModel({
    this.id,
    required this.plantId,
    this.userId,
    this.activityType = 'Penyiraman',
    required this.wateredAt,
    this.notes,
    this.photoUrl,
  });

  factory WateringHistoryModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return WateringHistoryModel(
      id: json['id']?.toString(),
      plantId: json['plant_id'].toString(),
      userId: json['user_id']?.toString(),
      activityType: json['activity_type']?.toString() ?? 'Penyiraman',
      wateredAt: DateTime.parse(
        json['watered_at'].toString(),
      ),
      notes: json['notes']?.toString(),
      photoUrl: json['photo_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'plant_id': plantId,
      if (userId != null) 'user_id': userId,
      'activity_type': activityType,
      'watered_at': wateredAt.toIso8601String(),
      'notes': notes,
      if (photoUrl != null) 'photo_url': photoUrl,
    };
  }
}
