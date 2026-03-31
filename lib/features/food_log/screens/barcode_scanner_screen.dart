import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/models/food_log_model.dart';

import '../../../core/providers/providers.dart';

/// Full-screen barcode scanner with overlay guide and result bottom sheet.
class BarcodeScannerScreen extends ConsumerStatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  ConsumerState<BarcodeScannerScreen> createState() =>
      _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  bool _isProcessing = false;
  bool _hasResult = false;
  String? _error;
  FoodLogEntry? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (_isProcessing || _hasResult) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final code = barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _error = null;
    });

    // Haptic feedback on detection
    HapticFeedback.mediumImpact();

    try {
      final barcodeService = ref.read(barcodeServiceProvider);
      final entry = await barcodeService.lookupBarcode(code);
      if (!mounted) return;
      setState(() {
        _result = entry;
        _hasResult = true;
        _isProcessing = false;
      });
      _showResultSheet();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isProcessing = false;
      });
      // Allow re-scan after error
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _error = null);
      });
    }
  }

  void _showResultSheet() {
    final entry = _result;
    if (entry == null) return;
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(24),
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Product name
            Text(
              entry.foodName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${entry.servingSize.toStringAsFixed(0)} ${entry.servingUnit} per serving',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),

            // Nutrition summary
            _NutritionRow(
              label: 'Calories',
              value: '${entry.nutrition.calories.toStringAsFixed(0)} kcal',
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MacroChip(
                    label: 'Protein',
                    grams: entry.nutrition.protein,
                    color: const Color(0xFF3498DB),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroChip(
                    label: 'Carbs',
                    grams: entry.nutrition.carbs,
                    color: const Color(0xFFE67E22),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroChip(
                    label: 'Fat',
                    grams: entry.nutrition.fat,
                    color: const Color(0xFFE74C3C),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MacroChip(
                    label: 'Fiber',
                    grams: entry.nutrition.fiber,
                    color: const Color(0xFF27AE60),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MacroChip(
                    label: 'Sugar',
                    grams: entry.nutrition.sugar,
                    color: const Color(0xFF9B59B6),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(child: SizedBox()),
              ],
            ),

            const SizedBox(height: 32),

            // Add to log button
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop(); // close sheet
                Navigator.of(context).pop(entry); // return to log screen
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add to Food Log'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() {
                  _hasResult = false;
                  _result = null;
                });
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              child: const Text('Scan Another'),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      // If sheet dismissed without action, allow re-scan
      if (mounted && _hasResult) {
        setState(() {
          _hasResult = false;
          _result = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Scan Barcode'),
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Camera
          MobileScanner(controller: _controller, onDetect: _onBarcodeDetected),

          // Scan overlay
          CustomPaint(painter: _ScanOverlayPainter(), size: Size.infinite),

          // Center guide text
          Positioned(
            bottom: 140,
            left: 0,
            right: 0,
            child: Text(
              _isProcessing
                  ? 'Looking up product…'
                  : _error ?? 'Point camera at a barcode',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _error != null ? Colors.redAccent : Colors.white70,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          // Loading indicator
          if (_isProcessing)
            const Center(child: CircularProgressIndicator(color: Colors.white)),

          // Torch toggle
          Positioned(
            bottom: 60,
            right: 24,
            child: IconButton.filledTonal(
              onPressed: () => _controller.toggleTorch(),
              icon: const Icon(Icons.flashlight_on_outlined),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white24,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Overlay painter ─────────────────────────────────────────────────
class _ScanOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = Colors.black54;
    final cutoutRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2 - 40),
      width: size.width * 0.75,
      height: 180,
    );

    // Draw dark overlay with cutout
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRRect(
          RRect.fromRectAndRadius(cutoutRect, const Radius.circular(16)),
        ),
      ),
      bgPaint,
    );

    // Draw corner brackets
    final bracketPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final bracketLen = 24.0;
    final r = cutoutRect;

    // Top-left
    canvas.drawLine(
      Offset(r.left, r.top + bracketLen),
      Offset(r.left, r.top),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(r.left, r.top),
      Offset(r.left + bracketLen, r.top),
      bracketPaint,
    );
    // Top-right
    canvas.drawLine(
      Offset(r.right, r.top + bracketLen),
      Offset(r.right, r.top),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(r.right, r.top),
      Offset(r.right - bracketLen, r.top),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawLine(
      Offset(r.left, r.bottom - bracketLen),
      Offset(r.left, r.bottom),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(r.left, r.bottom),
      Offset(r.left + bracketLen, r.bottom),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawLine(
      Offset(r.right, r.bottom - bracketLen),
      Offset(r.right, r.bottom),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(r.right, r.bottom),
      Offset(r.right - bracketLen, r.bottom),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Helper widgets ──────────────────────────────────────────────────
class _NutritionRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _NutritionRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String label;
  final double grams;
  final Color color;
  const _MacroChip({
    required this.label,
    required this.grams,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '${grams.toStringAsFixed(1)}g',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
