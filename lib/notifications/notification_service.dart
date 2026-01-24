import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Service for managing local notifications, specifically daily reminders.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const String _reminderEnabledKey = 'daily_reminder_enabled';
  static const String _reminderHourKey = 'daily_reminder_hour';
  static const String _reminderMinuteKey = 'daily_reminder_minute';

  static const int _dailyReminderId = 1;

  /// Initialize the notification service.
  Future<void> initialize() async {
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Reschedule reminder if it was enabled
    final config = await getReminderConfig();
    if (config.enabled) {
      await scheduleDailyReminder(config.hour, config.minute);
    }
  }

  /// Request notification permissions.
  Future<bool> requestPermissions() async {
    // Android 13+ requires explicit permission
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }

    // iOS permission request
    final ios = _notifications.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return true;
  }

  /// Schedule a daily reminder at the specified time.
  Future<void> scheduleDailyReminder(int hour, int minute) async {
    // Save the configuration first
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminderEnabledKey, true);
    await prefs.setInt(_reminderHourKey, hour);
    await prefs.setInt(_reminderMinuteKey, minute);

    // Cancel any existing reminder (ignore errors if not initialized)
    try {
      await _notifications.cancel(_dailyReminderId);
    } catch (e) {
      debugPrint('Could not cancel existing reminder: $e');
    }

    // Schedule the new reminder
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // If the time has already passed today, schedule for tomorrow
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'daily_reminder',
      'Daily Reminder',
      channelDescription: 'Reminds you to write in your diary',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      await _notifications.zonedSchedule(
        _dailyReminderId,
        'Time to reflect',
        'Take a moment to capture today\'s memories',
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('Daily reminder scheduled for $hour:$minute');
    } catch (e) {
      debugPrint('Failed to schedule reminder: $e');
      // Config is already saved, so the UI will show enabled
      // The reminder will be rescheduled on next app start
    }
  }

  /// Cancel the daily reminder.
  Future<void> cancelDailyReminder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminderEnabledKey, false);
    await _notifications.cancel(_dailyReminderId);
    debugPrint('Daily reminder cancelled');
  }

  /// Get the current reminder configuration.
  Future<ReminderConfig> getReminderConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return ReminderConfig(
      enabled: prefs.getBool(_reminderEnabledKey) ?? false,
      hour: prefs.getInt(_reminderHourKey) ?? 19,
      minute: prefs.getInt(_reminderMinuteKey) ?? 0,
    );
  }

  void _onNotificationTapped(NotificationResponse response) {
    // The app will be opened - handled by the main app
    debugPrint('Notification tapped: ${response.payload}');
  }
}

/// Configuration for the daily reminder.
class ReminderConfig {
  final bool enabled;
  final int hour;
  final int minute;

  const ReminderConfig({
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  String get formattedTime {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    final period = hour < 12 ? 'AM' : 'PM';
    return '$h:$m $period';
  }
}
