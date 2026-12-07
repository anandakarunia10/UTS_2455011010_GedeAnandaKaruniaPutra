import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(initSettings);
    await requestPermissions();
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await iosPlugin?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  int parseIntervalDays(String waterSchedule) {
    final lower = waterSchedule.trim().toLowerCase();
    if (lower.contains('daily') || lower.contains('harian')) {
      return 1;
    }
    if (lower.contains('regular') ||
        lower.contains('2-3') ||
        lower.contains('sedang')) {
      return 3;
    }
    if (lower.contains('minimum') ||
        lower.contains('mingguan') ||
        lower.contains('weekly')) {
      return 7;
    }
    final match = RegExp(r'\d+').firstMatch(lower);
    if (match != null) {
      final days = int.tryParse(match.group(0)!);
      if (days != null && days > 0) return days;
    }
    return 3;
  }

  Future<void> scheduleWateringReminder({
    required String plantId,
    required String plantName,
    required String waterSchedule,
  }) async {
    if (!_initialized) await init();

    final intervalDays = parseIntervalDays(waterSchedule);
    final scheduledDate = tz.TZDateTime.now(tz.local).add(
      Duration(days: intervalDays),
    );

    const androidDetails = AndroidNotificationDetails(
      'watering_reminders',
      'Pengingat Penyiraman',
      channelDescription: 'Notifikasi jadwal penyiraman tanaman',
      importance: Importance.high,
      priority: Priority.high,
    );
    const darwinDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    await _plugin.zonedSchedule(
      plantId.hashCode,
      'Waktunya Menyiram $plantName',
      'Tanaman $plantName sudah memasuki jadwal penyiraman berikutnya.',
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelReminder(String plantId) async {
    if (!_initialized) await init();
    await _plugin.cancel(plantId.hashCode);
  }
}
