import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class KitchenViewModel extends ChangeNotifier {
  static const _listsKey = 'kitchen_lists';
  static const _waterKey = 'water_intake';
  static const _waterDateKey = 'water_intake_date';

  Map<String, List<String>> _lists = {};
  double _waterLitres = 0;
  Future<void>? _initialization;

  List<String> items(String list) =>
      List.unmodifiable(_lists[list] ?? const <String>[]);

  double get waterLitres => _waterLitres;

  Future<void> initialize() async {
    _initialization ??= _load();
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
    await _saveList(list, current);
    return true;
  }

  Future<void> removeItem(String list, String value) async {
    await initialize();
    final current = List<String>.of(_lists[list] ?? const [])..remove(value);
    await _saveList(list, current);
  }

  Future<void> addWater() async {
    await initialize();
    final nextAmount = (_waterLitres + 0.25).clamp(0.0, 10.0);
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setDouble(_waterKey, nextAmount)) {
      throw StateError('Unable to save water intake.');
    }
    _waterLitres = nextAmount;
    notifyListeners();
  }

  Future<void> _load() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_listsKey);
    if (encoded != null) {
      try {
        final decoded = jsonDecode(encoded);
        if (decoded is Map) {
          _lists = decoded.map(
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
        }
      } on FormatException {
        await preferences.remove(_listsKey);
        _lists = {};
      }
    }

    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (preferences.getString(_waterDateKey) != today) {
      await preferences.setDouble(_waterKey, 0);
      await preferences.setString(_waterDateKey, today);
    }
    _waterLitres = preferences.getDouble(_waterKey) ?? 0;
    notifyListeners();
  }

  Future<void> _saveList(String list, List<String> values) async {
    final updated = Map<String, List<String>>.of(_lists)..[list] = values;
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setString(_listsKey, jsonEncode(updated))) {
      throw StateError('Unable to save $list.');
    }
    _lists = updated;
    notifyListeners();
  }
}
