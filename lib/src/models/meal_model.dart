class Meal {
  final String id;
  final String title;
  final String image;
  final String area;
  final String category;
  final String instructions;
  final List<String> ingredients;

  const Meal({
    required this.id,
    required this.title,
    required this.image,
    this.area = '',
    this.category = '',
    this.instructions = '',
    this.ingredients = const [],
  });

  factory Meal.fromJson(Map<String, dynamic> json) {
    final ingredients = <String>[];
    for (var index = 1; index <= 20; index++) {
      final ingredient = json['strIngredient$index']?.toString().trim() ?? '';
      final measure = json['strMeasure$index']?.toString().trim() ?? '';
      if (ingredient.isNotEmpty) {
        ingredients.add(measure.isEmpty ? ingredient : '$measure $ingredient');
      }
    }

    return Meal(
      id: json['idMeal']?.toString() ?? '',
      title: json['strMeal']?.toString() ?? 'Untitled recipe',
      image: json['strMealThumb']?.toString() ?? '',
      area: json['strArea']?.toString() ?? '',
      category: json['strCategory']?.toString() ?? '',
      instructions: json['strInstructions']?.toString() ?? '',
      ingredients: List.unmodifiable(ingredients),
    );
  }
}
