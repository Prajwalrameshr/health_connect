import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class FirebaseMessagingService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Initialize Firebase Messaging
  Future<void> init() async {
    try {
      // Request permission (required for iOS)
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        debugPrint('FirebaseMessagingService: User granted permission');
      } else {
        debugPrint('FirebaseMessagingService: User declined or has not accepted permission');
      }

      // Get FCM token for the device
      String? token = await _messaging.getToken();
      debugPrint('FirebaseMessagingService: FCM Token: $token');
      // TODO: Save this token to your backend/Firestore to send targeted push notifications

      // Listen for foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('FirebaseMessagingService: Received message in foreground: ${message.messageId}');
        if (message.notification != null) {
          debugPrint('Message also contained a notification: ${message.notification}');
          // You might want to show a local notification here
        }
      });
      
    } catch (e) {
      debugPrint('FirebaseMessagingService: Error initializing messaging: $e');
    }
  }
}

/// Top-level function to handle background messages
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If you need to use Firebase services in the background, make sure you call `initializeApp` here if not already done.
  // We avoid initializing it here unless required to prevent multiple initializations.
  debugPrint('FirebaseMessagingService: Handling a background message: ${message.messageId}');
}
