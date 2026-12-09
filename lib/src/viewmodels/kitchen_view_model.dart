import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/firebase_kitchen_store.dart';

class KitchenViewModel extends ChangeNotifier {
  static const _listsKey = 'kitchen_lists';
  static const _waterKey = 'water_intake';
  static const _waterDateKey = 'water_intake_date';

  KitchenViewModel({KitchenRemoteStore? remoteStore})
      : _remoteStore = remoteStore;

  final KitchenRemoteStore? _remoteStore;
  Map<String, List<String>> _lists = {};
  double _waterLitres = 0;
  String? _syncError;
  String? _activeUserId;
  bool _usingLegacyLocalData = false;
  Future<void>? _initialization;
  StreamSubscription<String?>? _userSubscription;
  StreamSubscription<Map<String, Object?>?>? _kitchenSubscription;

  List<String> items(String list) =>
      List.unmodifiable(_lists[list] ?? const <String>[]);

  double get waterLitres => _waterLitres;
  String? get syncError => _syncError;

  Future<void> initialize() async {
    _initialization ??= _initialize();
    try {
      await _initialization;
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<bool> addItem(String list, String value) async {
    final text = value.trim();
    if (text.isEmpty) return false;
    await initialize();
    final current = List<String>.of(_lists[list] ?? const []);
    if (current.any((item) => item.toLowerCase() == text.toLowerCase())) {
      return false;
    }
    current.insert(0, text);
    final updated = Map<String, List<String>>.of(_lists)..[list] = current;
    await _saveState(updated, _waterLitres);
    return true;
  }

  Future<void> removeItem(String list, String value) async {
    await initialize();
    final current = List<String>.of(_lists[list] ?? const [])..remove(value);
    final updated = Map<String, List<String>>.of(_lists)..[list] = current;
    await _saveState(updated, _waterLitres);
  }

  Future<void> addWater() async {
    await initialize();
    final nextAmount = (_waterLitres + 0.25).clamp(0.0, 10.0);
    await _saveState(_lists, nextAmount);
  }

  Future<void> _initialize() async {
    final remoteStore = _remoteStore;
    _activeUserId = remoteStore?.currentUserId;
    await _loadLocal(_activeUserId);
    if (remoteStore == null) return;

    _watchUser(_activeUserId);
    _userSubscription = remoteStore.userIds.listen(
      (userId) {
        if (userId == _activeUserId) return;
        unawaited(_activateUser(userId).catchError((Object error) {
          _setSyncError('Could not load kitchen data for this account: $error');
        }));
      },
      onError: (Object error, StackTrace stackTrace) {
        _setSyncError('Could not monitor Firebase sign-in state: $error');
      },
    );
  }

  Future<void> _activateUser(String? userId) async {
    await _kitchenSubscription?.cancel();
    _activeUserId = userId;
    _syncError = null;
    await _loadLocal(userId);
    if (userId != _activeUserId || userId == null) return;
    _watchUser(userId);
  }

  void _watchUser(String? userId) {
    final remoteStore = _remoteStore;
    if (userId == null || remoteStore == null) return;
    _kitchenSubscription = remoteStore.watchKitchen(userId).listen(
      (data) => unawaited(
        _receiveRemoteState(userId, data).catchError((Object error) {
          _setSyncError('Could not load kitchen data from Firebase: $error');
        }),
      ),
      onError: (Object error, StackTrace stackTrace) {
        if (userId == _activeUserId) {
          _setSyncError('Could not load kitchen data from Firebase: $error');
        }
      },
    );
  }

  Future<void> _receiveRemoteState(
    String userId,
    Map<String, Object?>? data,
  ) async {
    final remoteStore = _remoteStore;
    if (userId != _activeUserId || remoteStore == null) return;
    if (data == null) {
      if (_lists.isNotEmpty || _waterLitres > 0) {
        await remoteStore.saveKitchen(
          userId,
          _encodeState(_lists, _waterLitres),
        );
      }
      await _saveLocal(userId, _lists, _waterLitres);
      _usingLegacyLocalData = false;
      _syncError = null;
      return;
    }

    final remoteLists = <String, List<String>>{};
    final savedLists = data['lists'];
    if (savedLists is Map) {
      for (final entry in savedLists.entries) {
        if (entry.value is List) {
          remoteLists[entry.key.toString()] = (entry.value as List)
              .whereType<String>()
              .map((item) => item.trim())
              .where((item) => item.isNotEmpty)
              .toList();
        }
      }
    }

    var remoteWater = 0.0;
    final water = data['water'];
    final today = _today;
    if (water is Map && water['date'] == today) {
      final value = water['litres'];
      if (value is num) {
        remoteWater = value.toDouble().clamp(0, 10).toDouble();
      }
    }

    await _saveLocal(userId, remoteLists, remoteWater);
    if (userId != _activeUserId) return;
    _lists = remoteLists;
    _waterLitres = remoteWater;
    _syncError = null;
    _usingLegacyLocalData = false;
    notifyListeners();
  }

  Future<void> _loadLocal(String? userId) async {
    final preferences = await SharedPreferences.getInstance();
    final listsKey = _keyFor(_listsKey, userId);
    final waterKey = _keyFor(_waterKey, userId);
    final dateKey = _keyFor(_waterDateKey, userId);
    var savedLists = preferences.getString(listsKey);
    var savedWaterKey = waterKey;
    var savedDateKey = dateKey;
    _usingLegacyLocalData = false;

    if (userId != null && savedLists == null) {
      savedLists = preferences.getString(_listsKey);
    }
    if (userId != null &&
        (savedLists != null ||
            preferences.getDouble(_waterKey) != null ||
            preferences.getString(_waterDateKey) != null)) {
      savedWaterKey = _waterKey;
      savedDateKey = _waterDateKey;
      _usingLegacyLocalData = true;
    }

    _lists = _decodeLists(preferences, savedLists, listsKey);
    final today = _today;
    if (preferences.getString(savedDateKey) != today) {
      await preferences.setDouble(savedWaterKey, 0);
      await preferences.setString(savedDateKey, today);
    }
    _waterLitres = preferences.getDouble(savedWaterKey) ?? 0;
    notifyListeners();
  }

  Future<void> _saveState(
    Map<String, List<String>> lists,
    double waterLitres,
  ) async {
    final userId = _activeUserId;
    final remoteStore = _remoteStore;
    if (userId != null && remoteStore != null) {
      try {
        await remoteStore.saveKitchen(
          userId,
          _encodeState(lists, waterLitres),
        );
      } catch (error) {
        _setSyncError('Could not save kitchen data to Firebase: $error');
        rethrow;
      }
    }

    await _saveLocal(userId, lists, waterLitres);
    _lists = lists;
    _waterLitres = waterLitres;
    _syncError = null;
    _usingLegacyLocalData = false;
    notifyListeners();
  }

  Future<void> _saveLocal(
    String? userId,
    Map<String, List<String>> lists,
    double waterLitres,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final listsKey = _keyFor(_listsKey, userId);
    final waterKey = _keyFor(_waterKey, userId);
    final dateKey = _keyFor(_waterDateKey, userId);
    if (!await preferences.setString(listsKey, jsonEncode(lists))) {
      throw StateError('Unable to save kitchen lists.');
    }
    if (!await preferences.setDouble(waterKey, waterLitres)) {
      throw StateError('Unable to save water intake.');
    }
    if (!await preferences.setString(dateKey, _today)) {
      throw StateError('Unable to save water intake date.');
    }

    if (userId != null && _usingLegacyLocalData) {
      await preferences.remove(_listsKey);
      await preferences.remove(_waterKey);
      await preferences.remove(_waterDateKey);
    }
  }

  Map<String, Object?> _encodeState(
    Map<String, List<String>> lists,
    double waterLitres,
  ) {
    return {
      'lists': lists,
      'water': {'litres': waterLitres, 'date': _today},
    };
  }

  Map<String, List<String>> _decodeLists(
    SharedPreferences preferences,
    String? encoded,
    String key,
  ) {
    if (encoded == null) return {};
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map) return {};
      return decoded.map(
        (key, value) => MapEntry(
          key.toString(),
          value is List
              ? value
                  .whereType<String>()
                  .map((item) => item.trim())
                  .where((item) => item.isNotEmpty)
                  .toList(growable: false)
              : <String>[],
        ),
      );
    } on FormatException {
      unawaited(preferences.remove(key));
      return {};
    }
  }

  String _keyFor(String key, String? userId) =>
      userId == null ? key : '${key}_$userId';

  String get _today => DateTime.now().toIso8601String().substring(0, 10);

  void _setSyncError(String message) {
    _syncError = message;
    debugPrint(message);
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_userSubscription?.cancel());
    unawaited(_kitchenSubscription?.cancel());
    super.dispose();
  }
}
