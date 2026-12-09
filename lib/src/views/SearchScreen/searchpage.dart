import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_theme.dart';
import '../../models/meal_model.dart';
import '../../viewmodels/app_state.dart';
import '../../viewmodels/meal_view_model.dart';
import '../recipes/recipe_detail_screen.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> with ThemeColors {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.read<MealViewModel>().meals.isEmpty) {
        context.read<MealViewModel>().search('');
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search([String? query]) async {
    final value = (query ?? _searchController.text).trim();
    if (query != null) _searchController.text = query;
    if (value.isNotEmpty) {
      context.read<SearchViewModel>().performSearch(value);
    }
    await context.read<MealViewModel>().search(value);
  }

  @override
  Widget build(BuildContext context) {
    final searchState = context.watch<SearchViewModel>();
    final meals = context.watch<MealViewModel>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Find Your Food',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Search real recipes by name or ingredient',
                    style: TextStyle(color: Colors.grey.shade400),
                  ),
                  const SizedBox(height: 17),
                  TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    decoration: InputDecoration(
                      hintText: 'e.g. chicken, pasta',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        tooltip: 'Search recipes',
                        onPressed: _search,
                        icon: const Icon(Icons.arrow_forward),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (searchState.recentSearches.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ...searchState.recentSearches.map(
                      (query) => ActionChip(
                        label: Text(query),
                        onPressed: () => _search(query),
                      ),
                    ),
                    ActionChip(
                      label: const Text('Clear recent'),
                      onPressed: searchState.clearRecentSearches,
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Recipes',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (meals.query.isNotEmpty)
                    Text(
                      '“${meals.query}”',
                      style: TextStyle(color: Colors.grey.shade400),
                    ),
                ],
              ),
            ),
            Expanded(
              child: meals.isLoading
                  ? Center(child: CircularProgressIndicator(color: orange))
                  : meals.errorMessage != null
                      ? _ErrorState(
                          message: meals.errorMessage!,
                          onRetry: () => _search(meals.query),
                        )
                      : meals.meals.isEmpty
                          ? const Center(
                              child: Text(
                                'No matching recipes. Try another ingredient.',
                                style: TextStyle(color: Colors.white70),
                                textAlign: TextAlign.center,
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: () => _search(meals.query),
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 4, 20, 24),
                                itemCount: meals.meals.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) =>
                                    _RecipeTile(meal: meals.meals[index]),
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeTile extends StatelessWidget {
  const _RecipeTile({required this.meal});

  final Meal meal;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RecipeDetailScreen(meal: meal),
          ),
        ),
        child: SizedBox(
          height: 118,
          child: Row(
            children: [
              SizedBox(
                width: 118,
                height: 118,
                child: meal.image.isEmpty
                    ? const Icon(Icons.restaurant, color: Colors.white54)
                    : Image.network(
                        meal.image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.restaurant,
                          color: Colors.white54,
                        ),
                      ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        meal.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        [meal.area, meal.category]
                            .where((value) => value.isNotEmpty)
                            .join(' • ')
                            .ifEmpty('Tap to view recipe'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey.shade400),
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Icon(Icons.chevron_right, color: Colors.white54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
