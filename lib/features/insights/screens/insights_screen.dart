import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/providers/providers.dart';
import '../../../core/widgets/empty_state_widget.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final weeklyAsync = ref.watch(weeklyNutritionProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: weeklyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('Error loading insights', style: theme.textTheme.bodyLarge),
        ),
        data: (weeklyData) {
          // Calculate averages
          final days = weeklyData.length;
          if (days == 0) {
            return const EmptyStateWidget(
              icon: Icons.insights_outlined,
              message: 'Not enough data yet.\nStart logging meals to see insights!',
            );
          }

          final avgCalories = weeklyData.fold<double>(0, (s, d) => s + d.calories) / days;
          final avgProtein = weeklyData.fold<double>(0, (s, d) => s + d.protein) / days;
          final avgCarbs = weeklyData.fold<double>(0, (s, d) => s + d.carbs) / days;
          final avgFat = weeklyData.fold<double>(0, (s, d) => s + d.fat) / days;
          final calorieGoal = ref.watch(calorieGoalProvider);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            children: [
              // Weekly Calorie Trend
              _SectionHeader(title: '7-Day Calorie Trend'),
              const SizedBox(height: 8),
              _CalorieBarChart(
                dailyCalories: weeklyData.map((d) => d.calories).toList(),
                goal: calorieGoal,
              ),
              const SizedBox(height: 24),

              // Averages
              _SectionHeader(title: 'Daily Averages'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: 'Calories',
                      value: '${avgCalories.toInt()}',
                      unit: 'kcal',
                      icon: Icons.local_fire_department_rounded,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatTile(
                      label: 'Protein',
                      value: '${avgProtein.toInt()}',
                      unit: 'g/day',
                      icon: Icons.fitness_center_rounded,
                      color: AppTheme.proteinColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: 'Carbs',
                      value: '${avgCarbs.toInt()}',
                      unit: 'g/day',
                      icon: Icons.grain_rounded,
                      color: AppTheme.carbColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatTile(
                      label: 'Fat',
                      value: '${avgFat.toInt()}',
                      unit: 'g/day',
                      icon: Icons.water_drop_rounded,
                      color: AppTheme.fatColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Macro split
              _SectionHeader(title: 'Macro Split (Avg)'),
              const SizedBox(height: 8),
              _MacroSplitCard(protein: avgProtein, carbs: avgCarbs, fat: avgFat),
            ],
          );
        },
      ),
    );
  }
}

// ── Section Header ───────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

// ── Calorie Bar Chart ────────────────────────────────────────────
class _CalorieBarChart extends StatelessWidget {
  final List<double> dailyCalories;
  final double goal;

  const _CalorieBarChart({required this.dailyCalories, required this.goal});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxVal = [...dailyCalories, goal].fold<double>(0, (a, b) => a > b ? a : b);
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(
                  dailyCalories.length.clamp(0, 7),
                  (i) {
                    final cal = dailyCalories[i];
                    final height = maxVal > 0 ? (cal / maxVal) * 130 : 0.0;
                    final overGoal = cal > goal;

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${cal.toInt()}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 9,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: height.clamp(4.0, 130.0),
                              decoration: BoxDecoration(
                                color: overGoal
                                    ? theme.colorScheme.error.withValues(alpha: 0.7)
                                    : theme.colorScheme.primary.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(
                dailyCalories.length.clamp(0, 7),
                (i) => Expanded(
                  child: Text(
                    i < days.length ? days[i] : '',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 12,
                  height: 2,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Goal: ${goal.toInt()} kcal',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stat Tile ────────────────────────────────────────────────────
class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              '$label · $unit',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Macro Split Card ─────────────────────────────────────────────
class _MacroSplitCard extends StatelessWidget {
  final double protein;
  final double carbs;
  final double fat;

  const _MacroSplitCard({required this.protein, required this.carbs, required this.fat});

  @override
  Widget build(BuildContext context) {
    final total = protein + carbs + fat;
    final proteinPct = total > 0 ? (protein / total * 100).toDouble() : 0.0;
    final carbsPct = total > 0 ? (carbs / total * 100).toDouble() : 0.0;
    final fatPct = total > 0 ? (fat / total * 100).toDouble() : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Stacked bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 20,
                child: Row(
                  children: [
                    if (proteinPct > 0)
                      Flexible(
                        flex: proteinPct.round(),
                        child: Container(color: AppTheme.proteinColor),
                      ),
                    if (carbsPct > 0)
                      Flexible(
                        flex: carbsPct.round(),
                        child: Container(color: AppTheme.carbColor),
                      ),
                    if (fatPct > 0)
                      Flexible(
                        flex: fatPct.round(),
                        child: Container(color: AppTheme.fatColor),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Legend(color: AppTheme.proteinColor, label: 'Protein', pct: proteinPct),
                _Legend(color: AppTheme.carbColor, label: 'Carbs', pct: carbsPct),
                _Legend(color: AppTheme.fatColor, label: 'Fat', pct: fatPct),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final double pct;

  const _Legend({required this.color, required this.label, required this.pct});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(
          '$label ${pct.toInt()}%',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

