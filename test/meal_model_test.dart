import 'package:flutter_test/flutter_test.dart';
import 'package:MicroMinds/src/models/meal_model.dart';

void main() {
  test('parses MealDB recipe detail and measured ingredients', () {
    final meal = Meal.fromJson({
      'idMeal': '123',
      'strMeal': 'Tomato Pasta',
      'strMealThumb': 'https://example.test/pasta.jpg',
      'strArea': 'Italian',
      'strCategory': 'Pasta',
      'strInstructions': 'Boil pasta and add sauce.',
      'strIngredient1': 'Tomato',
      'strMeasure1': '2 cups',
      'strIngredient2': 'Pasta',
      'strMeasure2': '',
    });

    expect(meal.id, '123');
    expect(meal.title, 'Tomato Pasta');
    expect(meal.ingredients, ['2 cups Tomato', 'Pasta']);
    expect(meal.instructions, 'Boil pasta and add sauce.');
  });
}
