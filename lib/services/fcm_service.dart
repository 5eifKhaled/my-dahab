import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/gold_price.dart';

// Handle background messages (app closed or in background)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // FCM automatically shows the notification — nothing extra needed here
  print('[FCM] Background message: ${message.notification?.title}');
}

class FCMService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static String? _token;

  static String? get token => _token;

  static Future<void> init() async {
    // Register background handler FIRST
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Request permission
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      announcement: false,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('[FCM] Permission granted');
    } else {
      print('[FCM] Permission denied');
      return;
    }

    // Get token and register with server
    _token = await _messaging.getToken();
    if (_token != null) {
      print('[FCM] Token: $_token');
      await _registerWithServer(_token!);
    }

    // Refresh token when it changes
    _messaging.onTokenRefresh.listen((newToken) {
      _token = newToken;
      _registerWithServer(newToken);
    });

    // Handle notification tap when app is in background (not closed)
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      print('[FCM] Notification tapped: ${message.notification?.title}');
    });

    // Handle foreground messages — show them as Flutter snackbar
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('[FCM] Foreground: ${message.notification?.title}');
      // Notification is shown automatically by FCM on Android
    });
  }

  static Future<void> _registerWithServer(String token) async {
    try {
      final res = await http.post(
        Uri.parse('${GoldPriceService.serverUrl}/api/users/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'fcmToken': token, 'platform': 'android'}),
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        print('[FCM] ✓ Registered with server');
      } else {
        print('[FCM] Server returned ${res.statusCode}');
      }
    } catch (e) {
      print('[FCM] Registration failed: $e');
    }
  }
}
