import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';
import 'api_service.dart';

const _facilityChannelId = 'momlaunchpad_facility';
const _facilityChannelName = 'Health center messages';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background isolate — Firebase may need init if not already.
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Registers FCM tokens and shows facility message alerts.
class PushNotificationService {
  PushNotificationService(this._api);

  final ApiService _api;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String? _token;

  Future<void> initialize() async {
    if (_ready) return;
    try {
      if (Firebase.apps.isEmpty) {
        if (DefaultFirebaseOptions.enabled) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        } else {
          await Firebase.initializeApp();
        }
      }
    } catch (e) {
      debugPrint('Push: Firebase init skipped: $e');
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _local.initialize(
      settings: const InitializationSettings(
        android: android,
        iOS: DarwinInitializationSettings(),
      ),
    );

    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _facilityChannelId,
        _facilityChannelName,
        description: 'Messages and broadcasts from your health center',
        importance: Importance.high,
      ),
    );

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    FirebaseMessaging.onMessage.listen(_showForegroundMessage);

    _ready = true;
  }

  Future<void> registerToken() async {
    if (!_ready) await initialize();
    if (!_ready) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      _token = token;
      await _api.registerPushToken(
        token: token,
        platform: Platform.isIOS ? 'ios' : 'android',
      );
      FirebaseMessaging.instance.onTokenRefresh.listen((next) async {
        _token = next;
        try {
          await _api.registerPushToken(
            token: next,
            platform: Platform.isIOS ? 'ios' : 'android',
          );
        } catch (e) {
          debugPrint('Push: token refresh register failed: $e');
        }
      });
    } catch (e) {
      debugPrint('Push: register failed: $e');
    }
  }

  Future<void> unregisterToken() async {
    final token = _token;
    if (token == null) return;
    try {
      await _api.unregisterPushToken(token: token);
    } catch (e) {
      debugPrint('Push: unregister failed: $e');
    }
  }

  Future<void> _showForegroundMessage(RemoteMessage message) async {
    final title = message.notification?.title ??
        message.data['title'] ??
        'Health center update';
    final body =
        message.notification?.body ?? message.data['body'] ?? 'Open Updates to read it.';
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000000),
      title: title.toString(),
      body: body.toString(),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _facilityChannelId,
          _facilityChannelName,
          channelDescription: 'Messages and broadcasts from your health center',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
