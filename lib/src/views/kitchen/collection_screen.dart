import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_theme.dart';
import '../../models/meal_model.dart';
import '../../viewmodels/kitchen_view_model.dart';
import '../../viewmodels/meal_view_model.dart';
import '../recipes/recipe_detail_screen.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({
    required this.title,
    required this.listKey,
    required this.addHint,
    super.key,
  });

  final String title;
  final String listKey;
  final String addHint;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> with ThemeColors {
  Future<void> _addItem() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add to ${widget.title}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Navigator.pop(context, value),
          decoration: InputDecoration(hintText: widget.addHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;
    final text = value.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter an item for ${widget.title}.')),
      );
      return;
    }
    try {
      final added =
          await context.read<KitchenViewModel>().addItem(widget.listKey, text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            added ? '$text added.' : '$text is already in ${widget.title}.',
          ),
        ),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save item: $error')),
      );
    }
  }

  Future<void> _openRecipe(String title) async {
    final mealViewModel = context.read<MealViewModel>();
    await mealViewModel.search(title);
    if (!mounted) return;

    if (mealViewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mealViewModel.errorMessage!)),
      );
      return;
    }
    final matchingMeals = mealViewModel.meals.where(
      (meal) => meal.title.toLowerCase() == title.toLowerCase(),
    );
    final Meal? meal = matchingMeals.isEmpty ? null : matchingMeals.first;
    if (meal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            mealViewModel.errorMessage ??
                'Recipe details for "$title" are not available.',
          ),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailScreen(meal: meal)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<KitchenViewModel>().items(widget.listKey);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Add',
            onPressed: _addItem,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inbox_outlined,
                        color: Colors.grey.shade600, size: 52),
                    const SizedBox(height: 14),
                    Text(
                      'Nothing here yet',
                      style: TextStyle(
                        color: Colors.grey.shade300,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Use Add item to start your ${widget.title.toLowerCase()}.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 92),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final item = items[index];
                return Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    onTap:
                        widget.listKey == 'saved' || widget.listKey == 'history'
                            ? () => _openRecipe(item)
                            : null,
                    leading: Icon(
                      _iconFor(widget.listKey),
                      color: orange,
                    ),
                    title:
                        Text(item, style: const TextStyle(color: Colors.white)),
                    trailing: IconButton(
                      tooltip: 'Remove $item',
                      onPressed: () async {
                        final kitchenViewModel =
                            context.read<KitchenViewModel>();
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await kitchenViewModel.removeItem(
                            widget.listKey,
                            item,
                          );
                        } on Exception catch (error) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Could not remove item: $error'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.white60),
                    ),
                  ),
                );
              },
            ),
    );
  }

  IconData _iconFor(String key) {
    switch (key) {
      case 'pantry':
        return Icons.inventory_2_outlined;
      case 'grocery':
        return Icons.shopping_basket_outlined;
      case 'meal_plan':
        return Icons.restaurant_menu;
      case 'workout':
        return Icons.fitness_center;
      case 'dietary':
        return Icons.favorite_outline;
      case 'history':
        return Icons.history;
      default:
        return Icons.bookmark_outline;
    }
  }
}
