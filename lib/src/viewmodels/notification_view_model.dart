import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';

class NotificationViewModel extends ChangeNotifier {
  static const _storageKey = 'app_notifications';

  List<AppNotification> _notifications = [];
  Future<void>? _initialization;

  List<AppNotification> get notifications =>
      List.unmodifiable(_notifications);

  int get unreadCount =>
      _notifications.where((notification) => !notification.isRead).length;

  Future<void> initialize() => _initialization ??= _load();

  Future<void> addNotification(String title, String body) async {
    await initialize();
    final updated = [
      AppNotification(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        body: body,
        createdAt: DateTime.now(),
      ),
      ..._notifications,
    ];
    await _persist(updated);
    _notifications = updated;
    notifyListeners();
  }

  Future<void> markAsRead(String id) async {
    await initialize();
    final updated = _notifications
        .map(
          (notification) => notification.id == id
              ? notification.copyWith(isRead: true)
              : notification,
        )
        .toList();
    await _persist(updated);
    _notifications = updated;
    notifyListeners();
  }

  Future<void> clearAll() async {
    await initialize();
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.remove(_storageKey)) {
      throw StateError('Unable to clear saved notifications.');
    }
    _notifications = [];
    notifyListeners();
  }

  Future<void> _load() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(_storageKey);
    if (saved == null) return;

    final decoded = jsonDecode(saved) as List<dynamic>;
    _notifications = decoded
        .map(
          (item) => AppNotification.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<void> _persist(List<AppNotification> notifications) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded =
        jsonEncode(notifications.map((notification) => notification.toJson()).toList());
    if (!await preferences.setString(_storageKey, encoded)) {
      throw StateError('Unable to save notification.');
    }
  }
}
