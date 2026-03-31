import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../core/models/food_log_model.dart';
import '../../../core/providers/providers.dart';
import '../../../core/widgets/empty_state_widget.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selectedDate = ref.watch(selectedDateProvider);
    final nutrition = ref.watch(dailyNutritionProvider);
    final calorieGoal = ref.watch(calorieGoalProvider);
    final macroGoals = ref.watch(macroGoalsProvider);
    final logsAsync = ref.watch(dailyFoodLogsProvider);
    final isToday = _isSameDay(selectedDate, DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text(isToday ? 'Today' : DateFormat.MMMEd().format(selectedDate)),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined),
            onPressed: () => _pickDate(context, ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dailyFoodLogsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            // ── Calorie Ring ──────────────────────────────
            _CalorieRingCard(
              consumed: nutrition.calories,
              goal: calorieGoal,
              protein: nutrition.protein,
              carbs: nutrition.carbs,
              fat: nutrition.fat,
            ),
            const SizedBox(height: 16),

            // ── Macro Progress Bars ──────────────────────
            _MacroBarsCard(
              protein: nutrition.protein,
              carbs: nutrition.carbs,
              fat: nutrition.fat,
              proteinGoal: macroGoals['protein']!,
              carbsGoal: macroGoals['carbs']!,
              fatGoal: macroGoals['fat']!,
            ),
            const SizedBox(height: 24),

            // ── Today's Log ──────────────────────────────
            Row(
              children: [
                Text(
                  'Food Log',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '${logsAsync.valueOrNull?.length ?? 0} items',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            logsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (e, _) => EmptyStateWidget(
                icon: Icons.error_outline,
                message: 'Could not load food log',
              ),
              data: (logs) => logs.isEmpty
                  ? EmptyStateWidget(
                      icon: Icons.restaurant_outlined,
                      message: 'No food logged yet.\nTap + to get started!',
                    )
                  : _FoodLogList(logs: logs),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: ref.read(selectedDateProvider),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (picked != null) {
      ref.read(selectedDateProvider.notifier).state = picked;
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ── Calorie Ring Card ──────────────────────────────────────────────
class _CalorieRingCard extends StatelessWidget {
  final double consumed;
  final double goal;
  final double protein;
  final double carbs;
  final double fat;

  const _CalorieRingCard({
    required this.consumed,
    required this.goal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = (goal - consumed).clamp(0, goal);
    final progress = (consumed / goal).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
        child: Row(
          children: [
            // Ring
            SizedBox(
              width: 120,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation(
                        progress > 1.0 ? theme.colorScheme.error : theme.colorScheme.primary,
                      ),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        remaining.toInt().toString(),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                      Text(
                        'remaining',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 28),
            // Stats
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MiniStat(
                    label: 'Goal',
                    value: goal.toInt().toString(),
                    unit: 'kcal',
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 8),
                  _MiniStat(
                    label: 'Consumed',
                    value: consumed.toInt().toString(),
                    unit: 'kcal',
                    color: theme.colorScheme.primary,
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      _MacroDot(color: AppTheme.proteinColor, label: 'P', value: protein),
                      const SizedBox(width: 12),
                      _MacroDot(color: AppTheme.carbColor, label: 'C', value: carbs),
                      const SizedBox(width: 12),
                      _MacroDot(color: AppTheme.fatColor, label: 'F', value: fat),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(label, style: theme.textTheme.bodySmall),
        ),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(width: 4),
        Text(unit, style: theme.textTheme.bodySmall?.copyWith(color: color)),
      ],
    );
  }
}

class _MacroDot extends StatelessWidget {
  final Color color;
  final String label;
  final double value;

  const _MacroDot({required this.color, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label ${value.toInt()}g',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

// ── Macro Progress Bars Card ──────────────────────────────────────
class _MacroBarsCard extends StatelessWidget {
  final double protein, carbs, fat;
  final double proteinGoal, carbsGoal, fatGoal;

  const _MacroBarsCard({
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.proteinGoal,
    required this.carbsGoal,
    required this.fatGoal,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _MacroBar(label: 'Protein', value: protein, goal: proteinGoal, color: AppTheme.proteinColor),
            const SizedBox(height: 12),
            _MacroBar(label: 'Carbs', value: carbs, goal: carbsGoal, color: AppTheme.carbColor),
            const SizedBox(height: 12),
            _MacroBar(label: 'Fat', value: fat, goal: fatGoal, color: AppTheme.fatColor),
          ],
        ),
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  final String label;
  final double value;
  final double goal;
  final Color color;

  const _MacroBar({
    required this.label,
    required this.value,
    required this.goal,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = goal > 0 ? (value / goal).clamp(0.0, 1.0) : 0.0;

    return Column(
      children: [
        Row(
          children: [
            Text(label, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(
              '${value.toInt()}g / ${goal.toInt()}g',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: color.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

// ── Food Log List ─────────────────────────────────────────────────
class _FoodLogList extends StatelessWidget {
  final List<FoodLogEntry> logs;

  const _FoodLogList({required this.logs});

  @override
  Widget build(BuildContext context) {
    // Group by meal type
    final grouped = <MealType, List<FoodLogEntry>>{};
    for (final log in logs) {
      grouped.putIfAbsent(log.mealType, () => []).add(log);
    }

    final mealOrder = [MealType.breakfast, MealType.lunch, MealType.snack, MealType.dinner];

    return Column(
      children: mealOrder
          .where((mt) => grouped.containsKey(mt))
          .map((mt) => _MealSection(mealType: mt, entries: grouped[mt]!))
          .toList(),
    );
  }
}

class _MealSection extends StatelessWidget {
  final MealType mealType;
  final List<FoodLogEntry> entries;

  const _MealSection({required this.mealType, required this.entries});

  String get _label => switch (mealType) {
        MealType.breakfast => '🌅 Breakfast',
        MealType.lunch => '☀️ Lunch',
        MealType.snack => '🍎 Snack',
        MealType.dinner => '🌙 Dinner',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalCals = entries.fold<double>(0, (s, e) => s + e.nutrition.calories);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Row(
            children: [
              Text(_label, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(
                '${totalCals.toInt()} kcal',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        ...entries.map((entry) => _FoodLogTile(entry: entry)),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _FoodLogTile extends StatelessWidget {
  final FoodLogEntry entry;

  const _FoodLogTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = entry.nutrition;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Text(
          entry.foodName,
          style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'P: ${n.protein.toInt()}g  C: ${n.carbs.toInt()}g  F: ${n.fat.toInt()}g',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
        trailing: Text(
          '${n.calories.toInt()}',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

