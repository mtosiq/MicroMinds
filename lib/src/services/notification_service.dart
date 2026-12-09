import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../firebase_options.dart';

final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

class FirebaseMessagingService {
  FirebaseMessagingService._();

  static final FirebaseMessagingService instance = FirebaseMessagingService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  bool _initialized = false;

  static void registerBackgroundHandler() {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  Future<void> initialize({
    required Future<void> Function(String title, String body) onNotification,
  }) async {
    if (_initialized || kIsWeb) return;

    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('Notification permission was denied.');
      }

      final token = await _messaging.getToken();
      debugPrint(
        token == null
            ? 'FCM registration token is unavailable.'
            : 'FCM registration token acquired.',
      );
      _messaging.onTokenRefresh.listen(
        (_) => debugPrint('FCM registration token refreshed.'),
        onError: (Object error) {
          debugPrint('FCM token refresh failed: $error');
        },
      );
      FirebaseMessaging.onMessage.listen(
        (message) => _handleMessage(message, onNotification),
      );
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _handleMessage(message, onNotification),
      );

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        await _handleMessage(initialMessage, onNotification);
      }

      _initialized = true;
    } on FirebaseException catch (error) {
      debugPrint('Firebase Messaging initialization failed: ${error.message}');
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(content: Text('Notifications unavailable: ${error.message}')),
      );
    } on PlatformException catch (error) {
      debugPrint('Firebase Messaging initialization failed: ${error.message}');
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(content: Text('Notifications unavailable: ${error.message}')),
      );
    }
  }

  Future<String?> getToken() => _messaging.getToken();

  Future<void> _handleMessage(
    RemoteMessage message,
    Future<void> Function(String title, String body) onNotification,
  ) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if ((title == null || title.isEmpty) &&
        (body == null || body.isEmpty)) {
      return;
    }

    final displayTitle = title?.isNotEmpty == true ? title! : 'New notification';
    final displayBody = body ?? '';
    await onNotification(displayTitle, displayBody);
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(
          displayBody.isEmpty ? displayTitle : '$displayTitle: $displayBody',
        ),
      ),
    );
  }
}
