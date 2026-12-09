import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/meal_model.dart';

class MealApiService {
  static const _baseUrl = 'https://www.themealdb.com/api/json/v1/1';

  Future<List<Meal>> searchMeals(String query) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/search.php?s=${Uri.encodeQueryComponent(query)}'),
    );
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Recipe search failed (${response.statusCode}).',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final meals = data['meals'] as List<dynamic>? ?? const [];
    return meals
        .map((meal) => Meal.fromJson(meal as Map<String, dynamic>))
        .toList();
  }
}
