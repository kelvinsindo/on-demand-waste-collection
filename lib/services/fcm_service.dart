import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

// Background message handler
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("Background message: ${message.messageId}");

  if (message.notification != null) {
    debugPrint('Title: ${message.notification!.title}');
    debugPrint('Body: ${message.notification!.body}');
  }
}

class FCMService {
  final _firebaseMessaging = FirebaseMessaging.instance;
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> initializeFCM() async {
    // Set up background message handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Request notification permissions
    final settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      debugPrint('Notification permission granted');
      await _setupTokenAndListeners();
    } else {
      debugPrint('Notification permission denied');
    }
  }

  Future<void> _setupTokenAndListeners() async {
    final user = _auth.currentUser;
    if (user == null) return;

    // Configure platform settings
    await _configurePlatformSettings();

    // Get and save initial token
    final token = await _firebaseMessaging.getToken();
    if (token != null) {
      await _saveTokenToFirestore(user.uid, token);
      debugPrint('FCM Token: $token');
    }

    // Handle token refresh
    _firebaseMessaging.onTokenRefresh.listen((newToken) {
      _saveTokenToFirestore(user.uid, newToken);
      debugPrint('FCM Token refreshed');
    });

    // Set up message listeners
    _setupMessageListeners();
  }

  Future<void> _configurePlatformSettings() async {
    // iOS specific settings
    await _firebaseMessaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> _saveTokenToFirestore(String userId, String token) async {
    try {
      await _firestore.collection('users').doc(userId).set(
        {
          'fcmToken': token,
          'lastActive': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Error saving token: $e');
    }
  }

  void _setupMessageListeners() {
    // Foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Foreground message: ${message.notification?.title}');
      _handleForegroundMessage(message);
    });

    // Background/terminated messages (user taps notification)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('App opened from notification');
      _handleNotificationTap(message);
    });

    // Initial message when app is opened from terminated state
    _firebaseMessaging.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        debugPrint('App launched from notification');
        _handleNotificationTap(message);
      }
    });
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification != null) {
      debugPrint('Notification - Title: ${notification.title}');
      debugPrint('Notification - Body: ${notification.body}');

      // Here you can show a custom in-app notification
      // This could integrate with your existing notification system
    }
  }

  void _handleNotificationTap(RemoteMessage message) {
    final data = message.data;

    debugPrint('Notification data: $data');

    // Handle different notification types
    switch (data['type']) {
      case 'pickup_accepted':
        debugPrint('Navigate to tracking for request: ${data['requestId']}');
        // You would typically use a navigation service here
        break;
    // Add more cases as needed
      default:
        debugPrint('Unknown notification type: ${data['type']}');
    }
  }
}