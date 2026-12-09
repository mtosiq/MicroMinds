import 'package:flutter/material.dart';

import '../models/meal_model.dart';
import '../services/meal_api_service.dart';

class MealViewModel extends ChangeNotifier {
  MealViewModel(this.service);

  final MealApiService service;

  List<Meal> _meals = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _query = '';

  List<Meal> get meals => List.unmodifiable(_meals);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get query => _query;

  Future<void> search(String query) async {
    final normalizedQuery = query.trim();
    _query = normalizedQuery;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _meals = await service.searchMeals(normalizedQuery);
    } catch (_) {
      _errorMessage = 'Unable to load recipes. Check your connection and retry.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
