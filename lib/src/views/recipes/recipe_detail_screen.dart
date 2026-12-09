import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_theme.dart';
import '../../models/meal_model.dart';
import '../../viewmodels/kitchen_view_model.dart';

class RecipeDetailScreen extends StatelessWidget with ThemeColors {
  const RecipeDetailScreen({required this.meal, super.key});

  final Meal meal;

  @override
  Widget build(BuildContext context) {
    final kitchen = context.watch<KitchenViewModel>();
    final isSaved = kitchen.items('saved').contains(meal.title);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 270,
            pinned: true,
            actions: [
              IconButton(
                tooltip: isSaved ? 'Remove saved recipe' : 'Save recipe',
                onPressed: () async {
                  if (isSaved) {
                    await context
                        .read<KitchenViewModel>()
                        .removeItem('saved', meal.title);
                  } else {
                    await context
                        .read<KitchenViewModel>()
                        .addItem('saved', meal.title);
                  }
                },
                icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: meal.image.isEmpty
                  ? Container(
                      color: cardColor,
                      child: const Icon(Icons.restaurant,
                          color: Colors.white54, size: 56),
                    )
                  : Image.network(
                      meal.image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: cardColor,
                        child: const Icon(Icons.restaurant,
                            color: Colors.white54, size: 56),
                      ),
                    ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meal.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (meal.area.isNotEmpty || meal.category.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      [meal.area, meal.category]
                          .where((value) => value.isNotEmpty)
                          .join(' • '),
                      style: TextStyle(color: Colors.grey.shade400),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        await context
                            .read<KitchenViewModel>()
                            .addItem('history', meal.title);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Added to cooking history.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Mark as cooked'),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Ingredients',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (meal.ingredients.isEmpty)
                    _emptyData('Ingredient details are not available.')
                  else
                    ...meal.ingredients.map(
                      (ingredient) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.circle, size: 7, color: orange),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                ingredient,
                                style: const TextStyle(
                                    color: Colors.white70, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (meal.ingredients.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final kitchen = context.read<KitchenViewModel>();
                          for (final ingredient in meal.ingredients) {
                            await kitchen.addItem('grocery', ingredient);
                          }
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Ingredients added to grocery list.'),
                            ),
                          );
                        } catch (error) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Could not update grocery list: $error'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.shopping_basket_outlined),
                      label: const Text('Add ingredients to grocery list'),
                    ),
                  ],
                  const SizedBox(height: 26),
                  const Text(
                    'Instructions',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _emptyData(
                    meal.instructions.isEmpty
                        ? 'Cooking instructions are not available.'
                        : meal.instructions,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyData(String text) {
    return Text(
      text,
      style: const TextStyle(color: Colors.white70, height: 1.55),
    );
  }
}
