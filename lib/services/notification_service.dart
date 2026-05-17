import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/health_alert.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Notification clicked: ' + (response.payload ?? ''));
      },
    );

    _isInitialized = true;
  }

  /// Request permissions for showing notifications
  Future<void> requestPermissions() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  }

  /// Shows a high priority notification for a critical health anomaly
  Future<void> showAnomalyNotification(HealthAlert alert) async {
    if (!_isInitialized) await initialize();

    // Determine the notification channel and priority based on severity
    final String channelId = 'health_alert_' + alert.severity.name;
    final String channelName = 'Health Alerts (' + alert.severity.name + ')';
    
    Importance importance;
    Priority priority;
    
    switch (alert.severity) {
      case AlertSeverity.high:
        importance = Importance.max;
        priority = Priority.max;
        break;
      case AlertSeverity.medium:
        importance = Importance.high;
        priority = Priority.high;
        break;
      case AlertSeverity.low:
      default:
        importance = Importance.defaultImportance;
        priority = Priority.defaultPriority;
        break;
    }

    final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: 'Notifications for health anomalies',
      importance: importance,
      priority: priority,
      enableVibration: true,
      color: _getColorForSeverity(alert.severity),
      styleInformation: BigTextStyleInformation(
        alert.message + '\n\n' + alert.suggestion, // Expanded view content
        htmlFormatBigText: true,
        contentTitle: '<b>' + alert.title + '</b>',
        htmlFormatContentTitle: true,
        summaryText: 'Health Alert',
        htmlFormatSummaryText: true,
      ),
    );

    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    // Use a hash of the title as a consistent ID to prevent multi-spam of the same alert type
    final int notificationId = alert.title.hashCode;

    await _flutterLocalNotificationsPlugin.show(
      notificationId,
      alert.title,
      alert.message, // Short view content
      platformChannelSpecifics,
      payload: alert.severity.name,
    );
  }

  Color _getColorForSeverity(AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.high:
        return Colors.red;
      case AlertSeverity.medium:
        return Colors.orange;
      case AlertSeverity.low:
      default:
        return Colors.blue;
    }
  }
}
