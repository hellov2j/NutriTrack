import 'package:flutter/material.dart';

import '../../../core/models/food_log_model.dart';

/// A result card for a single AI-detected food item, with:
///  • Confidence badge  
///  • Checkbox to include/exclude when logging
///  • Expandable micronutrient breakdown
///  • Inline edit for food name and serving
class PhotoResultsCard extends StatelessWidget {
  final FoodLogEntry entry;
  final double confidence;
  final bool selected;
  final bool expanded;
  final ValueChanged<bool> onSelectedChanged;
  final VoidCallback onToggleExpand;
  final ValueChanged<String>? onFoodNameChanged;

  const PhotoResultsCard({
    super.key,
    required this.entry,
    required this.confidence,
    required this.selected,
    required this.expanded,
    required this.onSelectedChanged,
    required this.onToggleExpand,
    this.onFoodNameChanged,
  });

  // ── Confidence helpers ──────────────────────────────────────────
  Color _confidenceColor(BuildContext context) {
    if (confidence >= 0.8) return const Color(0xFF2ECC71);
    if (confidence >= 0.5) return const Color(0xFFFF8C42);
    return const Color(0xFFE74C3C);
  }

  String _confidenceLabel() {
    if (confidence >= 0.8) return 'High';
    if (confidence >= 0.5) return 'Medium';
    return 'Low';
  }

  IconData _confidenceIcon() {
    if (confidence >= 0.8) return Icons.verified_rounded;
    if (confidence >= 0.5) return Icons.help_outline_rounded;
    return Icons.warning_amber_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = entry.nutrition;
    final confColor = _confidenceColor(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: 0.6)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
          width: selected ? 2 : 1,
        ),
        color: theme.cardColor,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // ── Header row ────────────────────────────────────
            InkWell(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              onTap: onToggleExpand,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
                child: Row(
                  children: [
                    // Checkbox
                    Checkbox(
                      value: selected,
                      onChanged: (v) => onSelectedChanged(v ?? false),
                      activeColor: theme.colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    // Food name + serving
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.foodName,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              decoration: selected ? null : TextDecoration.lineThrough,
                              color: selected
                                  ? null
                                  : theme.colorScheme.onSurface.withValues(alpha: 0.4),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entry.servingSize % 1 == 0 ? entry.servingSize.toInt() : entry.servingSize} ${entry.servingUnit}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Confidence badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: confColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_confidenceIcon(), size: 14, color: confColor),
                          const SizedBox(width: 4),
                          Text(
                            _confidenceLabel(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: confColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Expand arrow
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 22,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Quick macro row (always visible) ─────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(48, 0, 16, 12),
              child: Row(
                children: [
                  _MacroPill(label: 'Cal', value: '${n.calories.toInt()}', color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  _MacroPill(label: 'P', value: '${n.protein.toInt()}g', color: const Color(0xFF3498DB)),
                  const SizedBox(width: 6),
                  _MacroPill(label: 'C', value: '${n.carbs.toInt()}g', color: const Color(0xFFE67E22)),
                  const SizedBox(width: 6),
                  _MacroPill(label: 'F', value: '${n.fat.toInt()}g', color: const Color(0xFF9B59B6)),
                ],
              ),
            ),

            // ── Expanded details ──────────────────────────────
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 250),
              crossFadeState: expanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
              firstChild: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(height: 1),
                    const SizedBox(height: 12),

                    // Additional macros
                    _DetailSection(
                      title: 'More Macros',
                      children: [
                        _DetailRow(label: 'Fiber', value: '${n.fiber.toStringAsFixed(1)} g'),
                        _DetailRow(label: 'Sugar', value: '${n.sugar.toStringAsFixed(1)} g'),
                      ],
                    ),

                    // Vitamins
                    if (n.vitamins.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _DetailSection(
                        title: 'Vitamins',
                        children: n.vitamins.entries
                            .where((e) => e.value > 0)
                            .map((e) => _DetailRow(
                                  label: _readableName(e.key),
                                  value: '${e.value.toStringAsFixed(1)} ${_vitaminUnit(e.key)}',
                                ))
                            .toList(),
                      ),
                    ],

                    // Minerals
                    if (n.minerals.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _DetailSection(
                        title: 'Minerals',
                        children: n.minerals.entries
                            .where((e) => e.value > 0)
                            .map((e) => _DetailRow(
                                  label: _readableName(e.key),
                                  value: '${e.value.toStringAsFixed(1)} mg',
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              secondChild: const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  // ── Name formatting ─────────────────────────────────────────────
  String _readableName(String key) {
    // vitaminA → Vitamin A,  calcium → Calcium
    final withSpaces = key.replaceAllMapped(
      RegExp(r'([a-z])([A-Z0-9])'),
      (m) => '${m.group(1)} ${m.group(2)}',
    );
    return withSpaces[0].toUpperCase() + withSpaces.substring(1);
  }

  String _vitaminUnit(String key) {
    const mcgKeys = {'vitaminA', 'vitaminD', 'vitaminK', 'vitaminB12', 'folate', 'selenium'};
    return mcgKeys.contains(key) ? 'mcg' : 'mg';
  }
}

// ── Small macro pill ─────────────────────────────────────────────
class _MacroPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label $value',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
      ),
    );
  }
}

// ── Detail section with title ────────────────────────────────────
class _DetailSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _DetailSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 6),
        ...children,
      ],
    );
  }
}

// ── Detail row (label : value) ───────────────────────────────────
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
