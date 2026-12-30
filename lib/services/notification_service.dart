import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const int _dailyReminderId = 1001;
  static const String _hourKey = 'notification_hour';
  static const String _minuteKey = 'notification_minute';

  // Android notification settings
  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        'fluentup_daily_reminders',
        'Daily Learning Reminders',
        channelDescription: 'Reminders to practise English every day.',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
      );

  // iOS notification settings
  static const DarwinNotificationDetails _iosDetails =
      DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

  // Shared notification settings
  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: _androidDetails,
    iOS: _iosDetails,
  );

  // Initialize notifications for Android and iOS
  static Future<void> initialize() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(settings: settings);
  }

  // Request notification permission on Android and iOS
  static Future<bool> requestPermission() async {
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin != null) {
      final bool? granted = await androidPlugin
          .requestNotificationsPermission();

      return granted ?? false;
    }

    final IOSFlutterLocalNotificationsPlugin? iosPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();

    if (iosPlugin != null) {
      final bool? granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      return granted ?? false;
    }

    return false;
  }

  // Get the saved reminder time
  static Future<({int hour, int minute})> getReminderTime() async {
    final prefs = await SharedPreferences.getInstance();

    return (
      hour: prefs.getInt(_hourKey) ?? 19,
      minute: prefs.getInt(_minuteKey) ?? 0,
    );
  }

  // Save reminder time
  static Future<void> setReminderTime({
    required int hour,
    required int minute,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(_hourKey, hour);
    await prefs.setInt(_minuteKey, minute);

    final enabled = prefs.getBool('notifications_enabled') ?? true;

    if (enabled) {
      await scheduleDailyReminder();
    }
  }

  // Schedule daily reminder
  static Future<void> scheduleDailyReminder() async {
    final reminderTime = await getReminderTime();
    final now = tz.TZDateTime.now(tz.local);

    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      reminderTime.hour,
      reminderTime.minute,
    );

    if (!scheduledDate.isAfter(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _notifications.zonedSchedule(
      id: _dailyReminderId,
      title: 'Time to practise English! 📚',
      body: 'Spend a few minutes learning new words with FluentUp.',
      scheduledDate: scheduledDate,
      notificationDetails: _notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // Cancel daily reminder
  static Future<void> cancelDailyReminder() async {
    await _notifications.cancel(id: _dailyReminderId);
  }

  // Enable or disable notifications
  static Future<void> setNotificationsEnabled(bool enabled) async {
    if (enabled) {
      final bool permissionGranted = await requestPermission();

      if (!permissionGranted) {
        throw Exception('Notification permission was not granted.');
      }

      await scheduleDailyReminder();
    } else {
      await cancelDailyReminder();
    }
  }
}
