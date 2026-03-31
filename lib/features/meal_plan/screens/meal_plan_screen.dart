import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/meal_plan_model.dart';
import '../../../core/providers/providers.dart';

/// Weekly meal plan screen — generates a 7-day plan via Gemini and displays
/// each day in a tab with breakfast / lunch / dinner / snack cards.
class MealPlanScreen extends ConsumerStatefulWidget {
  const MealPlanScreen({super.key});

  @override
  ConsumerState<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends ConsumerState<MealPlanScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  MealPlan? _mealPlan;
  bool _loading = false;
  String? _error;
  String _preference = 'Balanced';

  static const _preferences = [
    'Balanced',
    'High Protein',
    'Vegetarian',
    'Vegan',
    'Keto',
    'Mediterranean',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final gemini = ref.read(geminiServiceProvider);
      final goal = ref.read(calorieGoalProvider);
      final plan = await gemini.generateMealPlan(
        targetCalories: goal,
        dietaryPreference: _preference.toLowerCase(),
      );
      if (mounted) {
        setState(() {
          _mealPlan = plan;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal Plan'),
        bottom: _mealPlan != null
            ? TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: const [
                  Tab(text: 'Mon'),
                  Tab(text: 'Tue'),
                  Tab(text: 'Wed'),
                  Tab(text: 'Thu'),
                  Tab(text: 'Fri'),
                  Tab(text: 'Sat'),
                  Tab(text: 'Sun'),
                ],
              )
            : null,
      ),
      body: _buildBody(theme, cs),
    );
  }

  Widget _buildBody(ThemeData theme, ColorScheme cs) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Generating your meal plan…',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'This may take a moment',
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: cs.error),
              const SizedBox(height: 16),
              Text('Something went wrong', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                _error!,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _generate,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_mealPlan == null) return _emptyState(theme, cs);

    return TabBarView(
      controller: _tabController,
      children: _mealPlan!.days.map((day) => _dayView(day, theme, cs)).toList(),
    );
  }

  // ── Empty / generate state ─────────────────────────────────────
  Widget _emptyState(ThemeData theme, ColorScheme cs) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          Icon(Icons.restaurant_menu,
              size: 80, color: cs.primary.withValues(alpha: 0.5)),
          const SizedBox(height: 24),
          Text(
            'AI Meal Planner',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Generate a personalized 7-day meal plan based on your calorie goals and dietary preferences.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          // Preference selector
          DropdownButtonFormField<String>(
            initialValue: _preference,
            decoration: const InputDecoration(
              labelText: 'Dietary Preference',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.eco),
            ),
            items: _preferences
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) => setState(() => _preference = v ?? 'Balanced'),
          ),
          const SizedBox(height: 16),
          // Calorie goal info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.local_fire_department, color: cs.primary),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily Target',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        )),
                    Text(
                      '${ref.watch(calorieGoalProvider).toStringAsFixed(0)} kcal',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              onPressed: _generate,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Generate Meal Plan'),
            ),
          ),
        ],
      ),
    );
  }

  // ── Day tab view ───────────────────────────────────────────────
  Widget _dayView(MealPlanDay day, ThemeData theme, ColorScheme cs) {
    final total = day.totalNutrition;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      children: [
        // Daily summary chip row
        Wrap(
          spacing: 8,
          children: [
            _nutriChip('${total.calories.toStringAsFixed(0)} kcal',
                Icons.local_fire_department, cs.error, cs),
            _nutriChip('P ${total.protein.toStringAsFixed(0)}g',
                Icons.fitness_center, cs.primary, cs),
            _nutriChip('C ${total.carbs.toStringAsFixed(0)}g',
                Icons.grain, cs.tertiary, cs),
            _nutriChip('F ${total.fat.toStringAsFixed(0)}g',
                Icons.water_drop, cs.secondary, cs),
          ],
        ),
        const SizedBox(height: 16),
        ...day.meals.map((meal) => _mealCard(meal, theme, cs)),
      ],
    );
  }

  Widget _nutriChip(String label, IconData icon, Color color, ColorScheme cs) {
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label, style: TextStyle(fontSize: 12, color: color)),
      backgroundColor: color.withValues(alpha: 0.1),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }

  // ── Meal card ──────────────────────────────────────────────────
  Widget _mealCard(PlannedMeal meal, ThemeData theme, ColorScheme cs) {
    final mealIcon = switch (meal.mealType) {
      'breakfast' => Icons.wb_sunny,
      'lunch' => Icons.wb_cloudy,
      'dinner' => Icons.nightlight_round,
      _ => Icons.cookie,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: cs.primaryContainer,
          child: Icon(mealIcon, color: cs.onPrimaryContainer, size: 20),
        ),
        title: Text(meal.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${meal.mealType[0].toUpperCase()}${meal.mealType.substring(1)}  •  '
          '${meal.nutrition.calories.toStringAsFixed(0)} kcal',
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (meal.description.isNotEmpty) ...[
                  Text(meal.description, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                ],
                // Macro row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _macroLabel('Protein', meal.nutrition.protein, 'g', cs.primary),
                    _macroLabel('Carbs', meal.nutrition.carbs, 'g', cs.tertiary),
                    _macroLabel('Fat', meal.nutrition.fat, 'g', cs.secondary),
                    _macroLabel('Fiber', meal.nutrition.fiber, 'g', cs.outline),
                  ],
                ),
                if (meal.ingredients.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 4),
                  Text('Ingredients',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      )),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: meal.ingredients
                        .map((i) => Chip(
                              label: Text(i, style: const TextStyle(fontSize: 11)),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _macroLabel(String label, double value, String unit, Color color) {
    return Column(
      children: [
        Text(
          '${value.toStringAsFixed(0)}$unit',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 11, color: color.withValues(alpha: 0.7))),
      ],
    );
  }
}
