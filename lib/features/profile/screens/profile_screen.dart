import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late TextEditingController _calorieController;
  late TextEditingController _proteinController;
  late TextEditingController _carbsController;
  late TextEditingController _fatController;

  @override
  void initState() {
    super.initState();
    _calorieController = TextEditingController();
    _proteinController = TextEditingController();
    _carbsController = TextEditingController();
    _fatController = TextEditingController();
  }

  @override
  void dispose() {
    _calorieController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(firebaseAuthProvider).currentUser;
    final calorieGoal = ref.watch(calorieGoalProvider);
    final macroGoals = ref.watch(macroGoalsProvider);

    // Update controllers if not being edited
    if (!_calorieController.text.contains(RegExp(r'[0-9]')) || _calorieController.text.isEmpty) {
      _calorieController.text = calorieGoal.toInt().toString();
    }
    if (_proteinController.text.isEmpty) _proteinController.text = macroGoals['protein']!.toInt().toString();
    if (_carbsController.text.isEmpty) _carbsController.text = macroGoals['carbs']!.toInt().toString();
    if (_fatController.text.isEmpty) _fatController.text = macroGoals['fat']!.toInt().toString();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          // ── User Info ──────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
                    child: Text(
                      (user?.displayName ?? user?.email ?? '?').substring(0, 1).toUpperCase(),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'User',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          user?.email ?? '',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Daily Goals ──────────────────────────────
          Text('Daily Goals', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),

          _GoalField(
            controller: _calorieController,
            label: 'Calorie Goal',
            suffix: 'kcal',
            icon: Icons.local_fire_department_rounded,
            onSubmitted: (val) {
              final v = double.tryParse(val);
              if (v != null && v > 0) ref.read(calorieGoalProvider.notifier).setGoal(v);
            },
          ),
          const SizedBox(height: 8),
          _GoalField(
            controller: _proteinController,
            label: 'Protein Goal',
            suffix: 'g',
            icon: Icons.fitness_center_rounded,
            onSubmitted: (val) {
              final v = double.tryParse(val);
              if (v != null && v > 0) {
                ref.read(macroGoalsProvider.notifier).state = {
                  ...macroGoals,
                  'protein': v,
                };
              }
            },
          ),
          const SizedBox(height: 8),
          _GoalField(
            controller: _carbsController,
            label: 'Carbs Goal',
            suffix: 'g',
            icon: Icons.grain_rounded,
            onSubmitted: (val) {
              final v = double.tryParse(val);
              if (v != null && v > 0) {
                ref.read(macroGoalsProvider.notifier).state = {
                  ...macroGoals,
                  'carbs': v,
                };
              }
            },
          ),
          const SizedBox(height: 8),
          _GoalField(
            controller: _fatController,
            label: 'Fat Goal',
            suffix: 'g',
            icon: Icons.water_drop_rounded,
            onSubmitted: (val) {
              final v = double.tryParse(val);
              if (v != null && v > 0) {
                ref.read(macroGoalsProvider.notifier).state = {
                  ...macroGoals,
                  'fat': v,
                };
              }
            },
          ),

          const SizedBox(height: 32),

          // ── Sign Out ──────────────────────────────────
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(firebaseAuthProvider).signOut();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.3)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),

          const SizedBox(height: 16),
          Center(
            child: Text(
              'Version 1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String suffix;
  final IconData icon;
  final void Function(String) onSubmitted;

  const _GoalField({
    required this.controller,
    required this.label,
    required this.suffix,
    required this.icon,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: label,
                  suffixText: suffix,
                  border: InputBorder.none,
                  filled: false,
                ),
                onSubmitted: onSubmitted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
