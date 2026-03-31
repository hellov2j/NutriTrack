import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'barcode_scanner_screen.dart';
import '../widgets/photo_results_card.dart';

import '../../../core/models/food_log_model.dart';
import '../../../core/models/nutrition_model.dart';
import '../../../core/providers/providers.dart';

class LogFoodScreen extends ConsumerStatefulWidget {
  const LogFoodScreen({super.key});

  @override
  ConsumerState<LogFoodScreen> createState() => _LogFoodScreenState();
}

class _LogFoodScreenState extends ConsumerState<LogFoodScreen> {
  final _textController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  // ── Single-result mode (text / barcode) ─────────────────────────
  String? _foodName;
  NutritionData? _nutrition;
  String? _servingSize;
  File? _photoFile;

  // ── Multi-result mode (photo analysis) ──────────────────────────
  List<({FoodLogEntry entry, double confidence})> _photoResults = [];
  final Set<int> _selectedIndices = {};
  final Set<int> _expandedIndices = {};

  bool get _hasPhotoResults => _photoResults.isNotEmpty;
  bool get _hasSingleResult => _nutrition != null && !_hasPhotoResults;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  // ── Photo Analysis (multi-item) ─────────────────────────────────
  Future<void> _analyzePhoto(ImageSource source) async {
    if (_isLoading) return; // guard against duplicate calls
    try {
      final picker = ImagePicker();
      final picked =
          await picker.pickImage(source: source, maxWidth: 1024, imageQuality: 85);
      if (picked == null) return;

      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _photoFile = File(picked.path);
        _photoResults = [];
        _selectedIndices.clear();
        _expandedIndices.clear();
        _nutrition = null;
        _foodName = null;
        _servingSize = null;
      });

      final gemini = ref.read(geminiServiceProvider);
      final bytes = await File(picked.path).readAsBytes();
      final results = await gemini.analyzePhotoDetailed(bytes);

      if (results.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'No food detected in the photo.';
        });
        return;
      }

      setState(() {
        _photoResults = results;
        _selectedIndices.addAll(List.generate(results.length, (i) => i));
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not analyze the photo. Please try again.';
      });
    }
  }

  // ── Text Analysis (single-item) ─────────────────────────────────
  Future<void> _analyzeText() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isLoading) return; // guard against duplicate calls

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final gemini = ref.read(geminiServiceProvider);
      final result = await gemini.parseFoodDescription(text);

      setState(() {
        _foodName = result['foodName'] as String?;
        _nutrition = result['nutrition'] as NutritionData?;
        _servingSize = result['servingSize'] as String?;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not analyze the text. Please try again.';
      });
    }
  }

  // ── Barcode Scan (single-item) ──────────────────────────────────
  Future<void> _scanBarcode() async {
    final entry = await Navigator.of(context).push<FoodLogEntry>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (entry == null || !mounted) return;

    setState(() {
      _foodName = entry.foodName;
      _nutrition = entry.nutrition;
      _servingSize =
          '${entry.servingSize.toStringAsFixed(0)} ${entry.servingUnit}';
    });
  }

  // ── Save: single item ──────────────────────────────────────────
  Future<void> _saveSingleFoodLog() async {
    if (_foodName == null || _nutrition == null) return;

    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      setState(() => _errorMessage = 'Please sign in to save food logs.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final mealType = ref.read(selectedMealTypeProvider);
      final entry = FoodLogEntry(
        id: '',
        userId: userId,
        foodName: _foodName!,
        nutrition: _nutrition!,
        servingSize: 1.0,
        servingUnit: _servingSize ?? '1 serving',
        mealType: mealType,
        date: DateTime.now(),
        source: _photoFile != null ? FoodSource.photoAi : FoodSource.textAi,
        createdAt: DateTime.now(),
      );

      final repo = ref.read(foodLogRepositoryProvider);
      await repo.add(entry);

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to save. Please try again.';
      });
    }
  }

  // ── Save: batch photo items ────────────────────────────────────
  Future<void> _savePhotoResults() async {
    if (_selectedIndices.isEmpty) return;

    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      setState(() => _errorMessage = 'Please sign in to save food logs.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final mealType = ref.read(selectedMealTypeProvider);
      final repo = ref.read(foodLogRepositoryProvider);

      for (final idx in _selectedIndices) {
        final r = _photoResults[idx];
        final entry = FoodLogEntry(
          id: '',
          userId: userId,
          foodName: r.entry.foodName,
          nutrition: r.entry.nutrition,
          servingSize: r.entry.servingSize,
          servingUnit: r.entry.servingUnit,
          mealType: mealType,
          date: DateTime.now(),
          source: FoodSource.photoAi,
          createdAt: DateTime.now(),
        );
        await repo.add(entry);
      }

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to save. Please try again.';
      });
    }
  }

  // ── Reset all state ─────────────────────────────────────────────
  void _reset() {
    setState(() {
      _nutrition = null;
      _foodName = null;
      _servingSize = null;
      _photoFile = null;
      _photoResults = [];
      _selectedIndices.clear();
      _expandedIndices.clear();
      _textController.clear();
      _errorMessage = null;
    });
  }

  // ── Computed totals for photo results ──────────────────────────
  NutritionData get _selectedTotals {
    var total = const NutritionData();
    for (final idx in _selectedIndices) {
      total = total + _photoResults[idx].entry.nutrition;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mealType = ref.watch(selectedMealTypeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Food'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Meal Type Picker ──────────────────────────
            Text('Meal',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SegmentedButton<MealType>(
              segments: const [
                ButtonSegment(value: MealType.breakfast, label: Text('Brkfst')),
                ButtonSegment(value: MealType.lunch, label: Text('Lunch')),
                ButtonSegment(value: MealType.snack, label: Text('Snack')),
                ButtonSegment(value: MealType.dinner, label: Text('Dinner')),
              ],
              selected: {mealType},
              onSelectionChanged: (sel) {
                ref.read(selectedMealTypeProvider.notifier).state = sel.first;
              },
            ),
            const SizedBox(height: 24),

            // ── Input Methods (when no results yet) ──────
            if (!_hasSingleResult && !_hasPhotoResults && !_isLoading) ...[
              Text(
                'How would you like to log?',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: _LogOptionButton(
                      icon: Icons.camera_alt_outlined,
                      label: 'Camera',
                      color: const Color(0xFF3498DB),
                      onTap: () => _analyzePhoto(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LogOptionButton(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      color: const Color(0xFF9B59B6),
                      onTap: () => _analyzePhoto(ImageSource.gallery),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LogOptionButton(
                      icon: Icons.qr_code_scanner_rounded,
                      label: 'Barcode',
                      color: const Color(0xFF27AE60),
                      onTap: _scanBarcode,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child:
                        Text('or type it in', style: theme.textTheme.bodySmall),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 20),

              TextField(
                controller: _textController,
                decoration: InputDecoration(
                  hintText: '"2 eggs and toast with butter"',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.send_rounded),
                    onPressed: _analyzeText,
                  ),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _analyzeText(),
              ),
            ],

            // ── Loading animation ─────────────────────────
            if (_isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    if (_photoFile != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(_photoFile!,
                            height: 200, fit: BoxFit.cover),
                      ),
                      const SizedBox(height: 20),
                    ],
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      'Analyzing with AI...',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),

            // ══════════════════════════════════════════════
            // ── PHOTO RESULTS (multi-item) ────────────────
            // ══════════════════════════════════════════════
            if (_hasPhotoResults && !_isLoading) ...[
              // Photo preview
              if (_photoFile != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(
                    _photoFile!,
                    height: 180,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Header with count
              Row(
                children: [
                  const Icon(Icons.auto_awesome, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    '${_photoResults.length} item${_photoResults.length == 1 ? '' : 's'} detected',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const Spacer(),
                  // Select-all / deselect-all
                  TextButton(
                    onPressed: () {
                      setState(() {
                        if (_selectedIndices.length == _photoResults.length) {
                          _selectedIndices.clear();
                        } else {
                          _selectedIndices.addAll(
                            List.generate(_photoResults.length, (i) => i),
                          );
                        }
                      });
                    },
                    child: Text(
                      _selectedIndices.length == _photoResults.length
                          ? 'Deselect all'
                          : 'Select all',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Result cards
              ...List.generate(_photoResults.length, (i) {
                final r = _photoResults[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PhotoResultsCard(
                    entry: r.entry,
                    confidence: r.confidence,
                    selected: _selectedIndices.contains(i),
                    expanded: _expandedIndices.contains(i),
                    onSelectedChanged: (v) {
                      setState(() {
                        if (v) {
                          _selectedIndices.add(i);
                        } else {
                          _selectedIndices.remove(i);
                        }
                      });
                    },
                    onToggleExpand: () {
                      setState(() {
                        if (_expandedIndices.contains(i)) {
                          _expandedIndices.remove(i);
                        } else {
                          _expandedIndices.add(i);
                        }
                      });
                    },
                  ),
                );
              }),

              // Totals summary
              if (_selectedIndices.isNotEmpty) ...[
                const SizedBox(height: 8),
                _TotalsSummary(
                  itemCount: _selectedIndices.length,
                  nutrition: _selectedTotals,
                ),
              ],

              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed:
                    _selectedIndices.isEmpty ? null : _savePhotoResults,
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  _selectedIndices.isEmpty
                      ? 'Select items to log'
                      : 'Add ${_selectedIndices.length} item${_selectedIndices.length == 1 ? '' : 's'} to Log',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _reset,
                child: const Text('Try Again'),
              ),
            ],

            // ══════════════════════════════════════════════
            // ── SINGLE RESULT (text / barcode) ────────────
            // ══════════════════════════════════════════════
            if (_hasSingleResult && !_isLoading) ...[
              if (_photoFile != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(_photoFile!,
                      height: 180,
                      fit: BoxFit.cover,
                      width: double.infinity),
                ),
                const SizedBox(height: 16),
              ],
              _ResultCard(
                foodName: _foodName!,
                nutrition: _nutrition!,
                servingSize: _servingSize ?? '1 serving',
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _saveSingleFoodLog,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Add to Log'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _reset,
                child: const Text('Try Again'),
              ),
            ],

            // ── Error message ─────────────────────────────
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  _errorMessage!,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ── Private widgets ───────────────────────────────────────────────
// ═══════════════════════════════════════════════════════════════════

// ── Totals summary bar ──────────────────────────────────────────
class _TotalsSummary extends StatelessWidget {
  final int itemCount;
  final NutritionData nutrition;

  const _TotalsSummary({required this.itemCount, required this.nutrition});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.functions_rounded,
              size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            'Total ($itemCount items)',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
            ),
          ),
          const Spacer(),
          Text(
            '${nutrition.calories.toInt()} kcal',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'P${nutrition.protein.toInt()} · C${nutrition.carbs.toInt()} · F${nutrition.fat.toInt()}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Log option button ───────────────────────────────────────────
class _LogOptionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _LogOptionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Single result card (text/barcode) ───────────────────────────
class _ResultCard extends StatelessWidget {
  final String foodName;
  final NutritionData nutrition;
  final String servingSize;

  const _ResultCard({
    required this.foodName,
    required this.nutrition,
    required this.servingSize,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome, size: 18),
                const SizedBox(width: 6),
                Text(
                  'AI Detected',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              foodName,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              servingSize,
              style: theme.textTheme.bodySmall?.copyWith(
                color:
                    theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NutrientColumn(
                    label: 'Calories',
                    value: '${nutrition.calories.toInt()}',
                    unit: 'kcal'),
                _NutrientColumn(
                    label: 'Protein',
                    value: '${nutrition.protein.toInt()}',
                    unit: 'g'),
                _NutrientColumn(
                    label: 'Carbs',
                    value: '${nutrition.carbs.toInt()}',
                    unit: 'g'),
                _NutrientColumn(
                    label: 'Fat',
                    value: '${nutrition.fat.toInt()}',
                    unit: 'g'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NutrientColumn extends StatelessWidget {
  final String label;
  final String value;
  final String unit;

  const _NutrientColumn(
      {required this.label, required this.value, required this.unit});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(value,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700)),
        Text(unit, style: theme.textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}
